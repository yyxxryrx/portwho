module portwho_core::win32 @feat(WIN32);
import std::os::win32, std::io::path;

excuse { CANNOT_GET_SIZE, ERROR_INSUFFICIENT_BUFFER, MALLOC_FAILED, CALL_FAILED }

fn uint? _fillTcpTable(Allocator allocator, Type[]* table, Af af, uint size) <Type> @local => @pool() {
    MibTcpTableOwnerPid{Type}* buf = tmalloc(size);
    if (buf == null) return MALLOC_FAILED~;
    uint ret = getExtendedTcpTable(buf, &size, 0, af, TCP_TABLE_OWNER_PID_LISTENER);
    switch (ret) {
        case 0:
            break;
        case 122:
            return size;
        default:
            return CALL_FAILED~;
    }
    *table = alloc::clone_slice(allocator, buf.table[:buf.dwNumEntries]);
    return 0;
}

fn Type[]? _getTcpTable(Allocator allocator, Af af) <Type> @local {
    uint size;
    uint ret = getExtendedTcpTable(null, &size, 0, af, TCP_TABLE_OWNER_PID_LISTENER);
    if (ret != 122) return CANNOT_GET_SIZE~;
    Type[] table;
    while (true) {
        size = _fillTcpTable{Type}(allocator, &table, af, size)!;
        if (size == 0) break;
    }
    return table;
}

fn MibTcpRowOwnerPid[]? getTcpV4Table(Allocator allocator) => _getTcpTable{MibTcpRowOwnerPid}(allocator, INET);
fn MibTcp6RowOwnerPid[]? getTcpV6Table(Allocator allocator) => _getTcpTable{MibTcp6RowOwnerPid}(allocator, INET6);

excuse { OPEN_PROCESS_FAILED, GET_PROCESS_NAME_FAILED }

fn String? get_process_name(Allocator allocator, uint pid) => @pool() {
    if (pid == 0) return "System Idle Process".copy(allocator);
    if (pid == 4) return "System".copy(allocator);

    Win32_HANDLE handle = openProcess(0x1000, 0, pid);
    if (handle == null) return OPEN_PROCESS_FAILED~;
    defer win32::closeHandle(handle);

    Char16[32768] buffer;
    uint size = buffer.len;

    int ret = queryFullProcessImageNameW(handle, 0, &buffer, &size);
    if (ret == 0) return GET_PROCESS_NAME_FAILED~;

    Path path = (Path)string::tfrom_utf16(buffer[:size])!;
    return path.basename().copy(allocator);
}

fn ushort ntohs16(ushort v) @inline {
    return ((v & 0xFF) << 8) | (v >> 8);
}