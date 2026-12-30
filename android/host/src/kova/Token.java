package kova;

import android.os.*;
import java.io.FileDescriptor;

/** What the system knows an activity by. Not a Binder: ActivityThread takes one of those for an activity inside another, which it won't start again. */
final class Token implements IBinder {
    public String getInterfaceDescriptor() { return "kova.Token"; }
    public boolean pingBinder() { return true; }
    public boolean isBinderAlive() { return true; }
    public IInterface queryLocalInterface(String descriptor) { return null; }
    public void dump(FileDescriptor fd, String[] args) { }
    public void dumpAsync(FileDescriptor fd, String[] args) { }
    public void shellCommand(FileDescriptor in, FileDescriptor out, FileDescriptor err, String[] args, ShellCallback shell, ResultReceiver result) { }
    public boolean transact(int code, Parcel data, Parcel reply, int flags) { return false; }
    public void linkToDeath(DeathRecipient recipient, int flags) { }
    public boolean unlinkToDeath(DeathRecipient recipient, int flags) { return true; }
}
