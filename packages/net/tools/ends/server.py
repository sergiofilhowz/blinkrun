"""server.py <plain port> <secure port> <cert> <key>: answers that end in every way a connection can; TLS 1.2 on the next port.

The path says how: `/<body>/<end>[/...]`. Bodies: `until` (nothing says how long), `length` and `chunks` (more was promised), `whole`
(all of it), `head` (a head without its end), `line` (that ends within a name), `none` (no answer), `warm` (a whole answer that keeps the connection, which ends 100 ms later);
`nul-value`, `nul-name`, `nul-reason` (whole, with a NUL byte there).
The port after the last one ends in the handshake.
Ends: `notify` (TLS says so first), `fin` (the connection just ends), `cut` (in the middle of a TLS record), `reset`.
"""
import socket, ssl, struct, sys, threading, time

BODY = b"b" * 3000
HEAD = b"HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nAccess-Control-Allow-Origin: *\r\nCache-Control: no-store\r\n"
ANSWERS = {
    "until": HEAD + b"\r\n" + BODY,
    "length": HEAD + b"Content-Length: 5000\r\n\r\n" + BODY,
    "chunks": HEAD + b"Transfer-Encoding: chunked\r\n\r\nbb8\r\n" + BODY + b"\r\n",
    "whole": HEAD + b"Content-Length: 3000\r\n\r\n" + BODY,
    "warm": HEAD + b"Content-Length: 3000\r\nConnection: keep-alive\r\n\r\n" + BODY,
    "head": HEAD,
    "line": HEAD[:-15],
    "none": b"",
    "nul-value": HEAD + b"X-One: a\0b\r\nContent-Length: 3000\r\n\r\n" + BODY,
    "nul-name": HEAD + b"X-O\0ne: ab\r\nContent-Length: 3000\r\n\r\n" + BODY,
    "nul-reason": HEAD.replace(b"OK", b"O\0K") + b"Content-Length: 3000\r\n\r\n" + BODY,
}


class Secure:
    def __init__(self, conn, context):
        self.conn, self.inward, self.outward = conn, ssl.MemoryBIO(), ssl.MemoryBIO()
        self.tls = context.wrap_bio(self.inward, self.outward, server_side=True)
        self.wait(self.tls.do_handshake)
        self.flush()

    def flush(self, cut=0):
        data = self.outward.read()
        self.conn.sendall(data[: len(data) - cut])

    def wait(self, act):
        while True:
            try:
                return act()
            except ssl.SSLWantReadError:
                self.flush()
                data = self.conn.recv(65536)
                if not data:
                    raise ConnectionError("gone")
                self.inward.write(data)

    def read(self):
        return self.wait(lambda: self.tls.read(65536))

    def send(self, data, cut=0):
        if data:
            self.tls.write(data)
        self.flush(cut)

    def notify(self):
        try:
            self.tls.unwrap()
        except ssl.SSLError:
            pass
        self.flush()


class Plain:
    def __init__(self, conn):
        self.conn = conn

    def read(self):
        return self.conn.recv(65536)

    def send(self, data, cut=0):
        self.conn.sendall(data)

    def notify(self):
        pass


def serve(conn, context):
    conn.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    try:
        line = Secure(conn, context) if context else Plain(conn)
        asked = b""
        while b"\r\n\r\n" not in asked:
            piece = line.read()
            if not piece:
                return
            asked += piece
        path = asked.split()[1].decode()
        print(("https " if context else "http ") + path, flush=True)
        parts = path.split("/")
        body, end = (parts + ["", ""])[1:3]
        if body not in ANSWERS:
            line.send(HEAD.replace(b"text/plain", b"text/html") + b"Content-Length: 2\r\nConnection: close\r\n\r\nok")
            line.notify()
            return
        # In two records, so that a cut leaves the first one whole.
        answer = ANSWERS[body]
        line.send(answer[: len(answer) // 2])
        line.send(answer[len(answer) // 2 :], 40 if end == "cut" else 0)
        time.sleep(0.1)
        if end == "notify":
            line.notify()
        if end == "reset":
            conn.setsockopt(socket.SOL_SOCKET, socket.SO_LINGER, struct.pack("ii", 1, 0))
    except (OSError, ssl.SSLError):
        pass
    finally:
        conn.close()


def shut(port):
    s = socket.create_server(("127.0.0.1", port), backlog=64)
    while True:
        conn = s.accept()[0]
        conn.recv(65536)
        conn.close()


def listen(port, context):
    s = socket.create_server(("127.0.0.1", port), backlog=64)
    while True:
        threading.Thread(target=serve, args=(s.accept()[0], context), daemon=True).start()


secure = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
secure.load_cert_chain(sys.argv[3], sys.argv[4])
older = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
older.load_cert_chain(sys.argv[3], sys.argv[4])
older.maximum_version = ssl.TLSVersion.TLSv1_2
threading.Thread(target=listen, args=(int(sys.argv[1]), None), daemon=True).start()
threading.Thread(target=shut, args=(int(sys.argv[2]) + 2,), daemon=True).start()
threading.Thread(target=listen, args=(int(sys.argv[2]) + 1, older), daemon=True).start()
print("ready", flush=True)
listen(int(sys.argv[2]), secure)
