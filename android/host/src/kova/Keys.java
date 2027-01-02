package kova;

import android.hardware.security.keymint.KeyParameter;
import android.hardware.security.keymint.KeyParameterValue;
import android.hardware.security.keymint.Tag;
import android.os.ServiceSpecificException;
import android.system.keystore2.Authorization;
import android.system.keystore2.CreateOperationResponse;
import android.system.keystore2.IKeystoreOperation;
import android.system.keystore2.IKeystoreSecurityLevel;
import android.system.keystore2.IKeystoreService;
import android.system.keystore2.KeyDescriptor;
import android.system.keystore2.KeyEntryResponse;
import android.system.keystore2.KeyMetadata;
import android.system.keystore2.KeyParameters;
import java.io.ByteArrayOutputStream;
import java.math.BigInteger;
import java.security.Key;
import java.security.KeyFactory;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.security.SecureRandom;
import java.security.Signature;
import java.security.spec.AlgorithmParameterSpec;
import java.security.spec.ECGenParameterSpec;
import java.security.spec.MGF1ParameterSpec;
import java.security.spec.PKCS8EncodedKeySpec;
import java.security.spec.RSAKeyGenParameterSpec;
import java.security.spec.X509EncodedKeySpec;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import javax.crypto.Cipher;
import javax.crypto.KeyAgreement;
import javax.crypto.Mac;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.IvParameterSpec;
import javax.crypto.spec.OAEPParameterSpec;
import javax.crypto.spec.PSource;
import javax.crypto.spec.SecretKeySpec;

/** The keystore (keystore2 and KeyMint): what is behind the provider "AndroidKeyStore". The keys live in this process, as long as it does. */
final class Keys {
    private static final int RSA = 1, EC = 3, AES = 32, TDES = 33, HMAC = 128;
    private static final int ENCRYPT = 0, DECRYPT = 1, SIGN = 2, AGREE = 6;
    private static final int ECB = 1, CBC = 2, CTR = 3, GCM = 32;
    private static final int OAEP = 2, PSS = 3, PKCS1 = 4, PKCS1_SIGN = 5, PKCS7 = 64;
    private static final String[] DIGESTS = {"NONE", "MD5", "SHA1", "SHA224", "SHA256", "SHA384", "SHA512"}, CURVES = {"secp224r1", "secp256r1", "secp384r1", "secp521r1"};
    private static final int APP = 0, KEY_ID = 4;     // Domain: by its name, or by the number that it got
    // ResponseCode, and KeyMint's ErrorCode below zero
    private static final int KEY_NOT_FOUND = 7, UNSUPPORTED_PURPOSE = -2, INCOMPATIBLE_PURPOSE = -3, UNSUPPORTED_ALGORITHM = -4, INCOMPATIBLE_BLOCK_MODE = -8, INCOMPATIBLE_PADDING = -11, INCOMPATIBLE_DIGEST = -13, INVALID_INPUT_LENGTH = -21, VERIFICATION_FAILED = -30, INVALID_ARGUMENT = -38, CALLER_NONCE_PROHIBITED = -55, HARDWARE_TYPE_UNAVAILABLE = -68, UNIMPLEMENTED = -100;

    private static final class Entry { long id; String alias; Key secret; KeyParameter[] params; byte[] certificate, chain; long made = System.currentTimeMillis(); }
    private static final Map<String, Entry> entries = new TreeMap<>(); private static long ids = 1;

    private static ServiceSpecificException no(int code, String why) { return new ServiceSpecificException(code, why); }
    private static KeyParameter find(KeyParameter[] l, int tag) { for (KeyParameter p : l) if (p.tag == tag) return p; return null; }
    private static int number(KeyParameter[] l, int tag, int otherwise) {
        KeyParameter p = find(l, tag); if (p == null) return otherwise;
        KeyParameterValue v = p.value; return tag == Tag.ALGORITHM ? v.getAlgorithm() : tag == Tag.BLOCK_MODE ? v.getBlockMode() : tag == Tag.PADDING ? v.getPaddingMode() : tag == Tag.PURPOSE ? v.getKeyPurpose()
            : tag == Tag.DIGEST || tag == Tag.RSA_OAEP_MGF_DIGEST ? v.getDigest() : tag == Tag.EC_CURVE ? v.getEcCurve() : v.getInteger();
    }
    private static KeyParameter with(int tag, KeyParameterValue v) { KeyParameter p = new KeyParameter(); p.tag = tag; p.value = v; return p; }
    /** What a key was made for is all that it does. */
    private static int allowed(Entry e, KeyParameter[] now, int tag, int otherwise, int error) {
        int want = number(now, tag, otherwise); boolean any = false;
        for (KeyParameter p : e.params) if (p.tag == tag) { any = true; if (number(new KeyParameter[] {p}, tag, 0) == want) return want; }
        if (!any && want == otherwise) return want; throw no(error, "the key wasn't made for it");
    }

    private static Entry entry(KeyDescriptor d) {
        for (Entry e : entries.values()) if (d.domain == KEY_ID ? e.id == d.nspace : e.alias.equals(d.alias)) return e;
        throw no(KEY_NOT_FOUND, "no such key");
    }
    private static KeyMetadata metadata(Entry e) {
        KeyMetadata m = new KeyMetadata(); m.key = new KeyDescriptor(); m.key.domain = KEY_ID; m.key.nspace = e.id; m.keySecurityLevel = 1; m.modificationTimeMs = e.made; m.certificate = e.certificate; m.certificateChain = e.chain;
        m.authorizations = new Authorization[e.params.length]; for (int i = 0; i < e.params.length; i++) { Authorization a = m.authorizations[i] = new Authorization(); a.securityLevel = 1; a.keyParameter = e.params[i]; }
        return m;
    }

    static Fake service() {
        Fake level = new Fake(IKeystoreSecurityLevel.class)
            .on("generateKey", a -> make((KeyDescriptor) a[0], (KeyParameter[]) a[2], null)).on("importKey", a -> make((KeyDescriptor) a[0], (KeyParameter[]) a[2], (byte[]) a[4]))
            .on("createOperation", a -> { synchronized (entries) { return operation(entry((KeyDescriptor) a[0]), (KeyParameter[]) a[1]); } })
            .on("importWrappedKey", a -> { throw no(UNIMPLEMENTED, "kova: no import of a wrapped key"); });
        return new Fake(IKeystoreService.class)
            .on("getSecurityLevel", a -> { if ((int) a[0] == 2) throw no(HARDWARE_TYPE_UNAVAILABLE, "no StrongBox"); return level.proxy; })
            .on("getKeyEntry", a -> { synchronized (entries) { Entry e = entry((KeyDescriptor) a[0]); KeyEntryResponse r = new KeyEntryResponse(); r.metadata = metadata(e); if (e.secret != null) r.iSecurityLevel = (IKeystoreSecurityLevel) level.proxy; return r; } })
            .on("deleteKey", a -> { synchronized (entries) { entries.remove(entry((KeyDescriptor) a[0]).alias); return null; } })
            .on("updateSubcomponent", a -> {
                KeyDescriptor d = (KeyDescriptor) a[0];
                synchronized (entries) {
                    Entry e; try { e = entry(d); } catch (ServiceSpecificException none) { if (d.domain != APP) throw none; e = new Entry(); e.id = ids++; e.alias = d.alias; e.params = new KeyParameter[0]; entries.put(e.alias, e); }     // a certificate without a key
                    e.certificate = (byte[]) a[1]; e.chain = (byte[]) a[2]; return null;
                }
            })
            .on("getNumberOfEntries", a -> { synchronized (entries) { return entries.size(); } })
            .on("listEntries", a -> list(null)).on("listEntriesBatched", a -> list((String) a[2]));
    }
    private static KeyDescriptor[] list(String after) {
        List<KeyDescriptor> l = new ArrayList<>();
        synchronized (entries) { for (Entry e : entries.values()) if (after == null || e.alias.compareTo(after) > 0) { KeyDescriptor d = new KeyDescriptor(); d.domain = APP; d.nspace = -1; d.alias = e.alias; l.add(d); } }
        return l.toArray(new KeyDescriptor[0]);
    }

    private static KeyMetadata make(KeyDescriptor d, KeyParameter[] params, byte[] given) throws Exception {
        if (find(params, Tag.ATTESTATION_CHALLENGE) != null) throw no(UNIMPLEMENTED, "kova: no attestation of a key");
        Entry e = new Entry(); e.alias = d.alias; int kind = number(params, Tag.ALGORITHM, 0), size = number(params, Tag.KEY_SIZE, 0);
        List<KeyParameter> all = new ArrayList<>(); for (KeyParameter p : params) if (p.tag != Tag.CERTIFICATE_SUBJECT && p.tag != Tag.CERTIFICATE_SERIAL && p.tag != Tag.CERTIFICATE_NOT_BEFORE && p.tag != Tag.CERTIFICATE_NOT_AFTER) all.add(p);
        if (kind == AES || kind == TDES || kind == HMAC) {
            byte[] k = given; if (k == null) new SecureRandom().nextBytes(k = new byte[kind == TDES ? 24 : size / 8]);
            e.secret = new SecretKeySpec(k, kind == AES ? "AES" : kind == TDES ? "DESede" : "Hmac"); if (find(params, Tag.KEY_SIZE) == null) all.add(with(Tag.KEY_SIZE, KeyParameterValue.integer(k.length * 8)));
        } else if (kind == RSA || kind == EC) {
            String name = kind == RSA ? "RSA" : "EC"; PublicKey open;
            if (given != null) {
                KeyFactory f = KeyFactory.getInstance(name, "AndroidOpenSSL"); e.secret = f.generatePrivate(new PKCS8EncodedKeySpec(given));
                open = kind == RSA ? f.generatePublic(new java.security.spec.RSAPublicKeySpec(((java.security.interfaces.RSAPrivateCrtKey) e.secret).getModulus(), ((java.security.interfaces.RSAPrivateCrtKey) e.secret).getPublicExponent())) : null;     // who imports an EC key brings its certificate
            } else {
                KeyPairGenerator g = KeyPairGenerator.getInstance(name, "AndroidOpenSSL"); KeyParameter exponent = find(params, Tag.RSA_PUBLIC_EXPONENT); int curve = number(params, Tag.EC_CURVE, size == 224 ? 0 : size == 384 ? 2 : size == 521 ? 3 : 1);
                if (kind == EC && curve >= CURVES.length) throw no(UNSUPPORTED_ALGORITHM, "kova: no Curve 25519");
                g.initialize(kind == RSA ? new RSAKeyGenParameterSpec(size, exponent == null ? RSAKeyGenParameterSpec.F4 : BigInteger.valueOf(exponent.value.getLongInteger())) : new ECGenParameterSpec(CURVES[curve]));
                KeyPair p = g.generateKeyPair(); e.secret = p.getPrivate(); open = p.getPublic();
            }
            if (open != null) e.certificate = certificate((PrivateKey) e.secret, open, params);
        } else throw no(UNSUPPORTED_ALGORITHM, "algorithm " + kind);
        all.add(with(Tag.ORIGIN, KeyParameterValue.origin(given == null ? 0 : 2))); e.params = all.toArray(new KeyParameter[0]);
        synchronized (entries) { e.id = ids++; entries.put(e.alias, e); return metadata(e); }
    }

    private interface Step { byte[] to(byte[] x) throws Exception; }
    private static CreateOperationResponse operation(Entry e, KeyParameter[] now) throws Exception {
        int kind = number(e.params, Tag.ALGORITHM, 0), purpose = allowed(e, now, Tag.PURPOSE, -1, INCOMPATIBLE_PURPOSE); CreateOperationResponse r = new CreateOperationResponse(); Step aad = null, update, finish;
        if (kind == HMAC && purpose == SIGN) {
            Mac m = Mac.getInstance("Hmac" + DIGESTS[allowed(e, now, Tag.DIGEST, 4, INCOMPATIBLE_DIGEST)], "AndroidOpenSSL"); m.init(e.secret); int bits = number(now, Tag.MAC_LENGTH, m.getMacLength() * 8);
            update = x -> { m.update(x); return null; }; finish = x -> java.util.Arrays.copyOf(m.doFinal(x), bits / 8);
        } else if (purpose == SIGN) {
            int digest = allowed(e, now, Tag.DIGEST, 0, INCOMPATIBLE_DIGEST), padding = kind == RSA ? allowed(e, now, Tag.PADDING, 0, INCOMPATIBLE_PADDING) : 0; if (kind == RSA && padding != PSS && padding != PKCS1_SIGN) throw no(INCOMPATIBLE_PADDING, "kova: no signature without padding");
            Signature s = Signature.getInstance(DIGESTS[digest] + "with" + (kind == EC ? "ECDSA" : "RSA") + (padding == PSS ? "/PSS" : ""), "AndroidOpenSSL"); s.initSign((PrivateKey) e.secret);
            update = x -> { s.update(x); return null; }; finish = x -> { s.update(x); return s.sign(); };
        } else if (purpose == AGREE) {
            KeyAgreement k = KeyAgreement.getInstance("ECDH", "AndroidOpenSSL"); k.init(e.secret); update = x -> null; finish = x -> { k.doPhase(KeyFactory.getInstance("EC", "AndroidOpenSSL").generatePublic(new X509EncodedKeySpec(x)), true); return k.generateSecret(); };
        } else if (purpose == ENCRYPT || purpose == DECRYPT) {
            Cipher c = cipher(e, kind, purpose, now, r); aad = x -> { c.updateAAD(x); return null; }; update = c::update; finish = c::doFinal;
        } else throw no(UNSUPPORTED_PURPOSE, "purpose " + purpose);
        Step associated = aad;
        r.iOperation = (IKeystoreOperation) new Fake(IKeystoreOperation.class)
            .on("updateAad", a -> { if (associated != null) step(associated, (byte[]) a[0]); return null; }).on("update", a -> step(update, (byte[]) a[0])).on("finish", a -> step(finish, a[0] == null ? new byte[0] : (byte[]) a[0])).proxy;
        return r;
    }
    private static byte[] step(Step s, byte[] x) throws Exception {
        try { return s.to(x); }
        catch (javax.crypto.AEADBadTagException e) { throw no(VERIFICATION_FAILED, "the tag is another"); } catch (javax.crypto.IllegalBlockSizeException e) { throw no(INVALID_INPUT_LENGTH, e.getMessage()); } catch (java.security.GeneralSecurityException e) { throw no(INVALID_ARGUMENT, e.getMessage()); }
    }
    private static Cipher cipher(Entry e, int kind, int purpose, KeyParameter[] now, CreateOperationResponse r) throws Exception {
        int way = purpose == ENCRYPT ? Cipher.ENCRYPT_MODE : Cipher.DECRYPT_MODE, padding = allowed(e, now, Tag.PADDING, 1, INCOMPATIBLE_PADDING);
        if (kind == RSA) {
            Cipher c = Cipher.getInstance("RSA/ECB/" + (padding == OAEP ? "OAEPPadding" : padding == PKCS1 ? "PKCS1Padding" : "NoPadding"), "AndroidOpenSSL"); String[] names = {"", "MD5", "SHA-1", "SHA-224", "SHA-256", "SHA-384", "SHA-512"};
            c.init(way, e.secret, padding == OAEP ? new OAEPParameterSpec(names[allowed(e, now, Tag.DIGEST, 4, INCOMPATIBLE_DIGEST)], "MGF1", new MGF1ParameterSpec(names[number(now, Tag.RSA_OAEP_MGF_DIGEST, 2)]), PSource.PSpecified.DEFAULT) : null); return c;
        }
        int mode = allowed(e, now, Tag.BLOCK_MODE, -1, INCOMPATIBLE_BLOCK_MODE); KeyParameter nonce = find(now, Tag.NONCE); byte[] iv = nonce == null ? null : nonce.value.getBlob();
        if (nonce != null && purpose == ENCRYPT && find(e.params, Tag.CALLER_NONCE) == null) throw no(CALLER_NONCE_PROHIBITED, "the key wasn't made for a nonce of the caller's");
        if (iv == null && mode != ECB) { new SecureRandom().nextBytes(iv = new byte[mode == GCM ? 12 : kind == TDES ? 8 : 16]); r.parameters = new KeyParameters(); r.parameters.keyParameter = new KeyParameter[] {with(Tag.NONCE, KeyParameterValue.blob(iv))}; }
        Cipher c = Cipher.getInstance((kind == AES ? "AES/" : "DESede/") + (mode == ECB ? "ECB" : mode == CBC ? "CBC" : mode == CTR ? "CTR" : "GCM") + (padding == PKCS7 ? "/PKCS5Padding" : "/NoPadding"), "AndroidOpenSSL");
        AlgorithmParameterSpec how = mode == ECB ? null : mode == GCM ? new GCMParameterSpec(number(now, Tag.MAC_LENGTH, 128), iv) : new IvParameterSpec(iv); c.init(way, e.secret, how); return c;
    }

    // The certificate that a new pair comes with, signed by itself
    private static byte[] der(int tag, byte[]... parts) {
        ByteArrayOutputStream o = new ByteArrayOutputStream(); int n = 0; for (byte[] p : parts) n += p.length; o.write(tag);
        if (n < 128) o.write(n); else { byte[] l = BigInteger.valueOf(n).toByteArray(); int skip = l[0] == 0 ? 1 : 0; o.write(0x80 | l.length - skip); o.write(l, skip, l.length - skip); }
        for (byte[] p : parts) o.write(p, 0, p.length); return o.toByteArray();
    }
    private static byte[] when(long ms) {
        java.time.ZonedDateTime t = java.time.Instant.ofEpochMilli(ms).atZone(java.time.ZoneOffset.UTC); boolean far = t.getYear() >= 2050;
        return der(far ? 0x18 : 0x17, t.format(java.time.format.DateTimeFormatter.ofPattern(far ? "yyyyMMddHHmmss'Z'" : "yyMMddHHmmss'Z'", java.util.Locale.ROOT)).getBytes());
    }
    private static byte[] certificate(PrivateKey by, PublicKey of, KeyParameter[] params) throws Exception {
        KeyParameter subject = find(params, Tag.CERTIFICATE_SUBJECT), serial = find(params, Tag.CERTIFICATE_SERIAL), from = find(params, Tag.CERTIFICATE_NOT_BEFORE), to = find(params, Tag.CERTIFICATE_NOT_AFTER); boolean rsa = of.getAlgorithm().equals("RSA");
        byte[] name = subject != null ? subject.value.getBlob() : new javax.security.auth.x500.X500Principal("CN=Android Keystore Key").getEncoded();
        byte[] with = rsa ? new byte[] {0x30, 13, 6, 9, 0x2a, (byte) 0x86, 0x48, (byte) 0x86, (byte) 0xf7, 13, 1, 1, 11, 5, 0} : new byte[] {0x30, 10, 6, 8, 0x2a, (byte) 0x86, 0x48, (byte) 0xce, 0x3d, 4, 3, 2};
        byte[] body = der(0x30, der(0xa0, der(2, new byte[] {2})), der(2, serial != null ? serial.value.getBlob() : new byte[] {1}), with, name, der(0x30, when(from == null ? 0 : from.value.getDateTime()), when(to == null ? 2461449600000L : to.value.getDateTime())), name, of.getEncoded());
        Signature s = Signature.getInstance(rsa ? "SHA256withRSA" : "SHA256withECDSA", "AndroidOpenSSL"); s.initSign(by); s.update(body);
        return der(0x30, body, with, der(3, new byte[] {0}, s.sign()));
    }
}
