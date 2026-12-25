module portwho_core;

struct ProcessInfo {
    Allocator allocator;
    uint pid;
    String name;
}

fn void ProcessInfo.free(&self) {
    if (self.name) alloc::free(self.allocator, self.name);
}

module portwho_core @feat(WIN32);
import portwho_core::win32;
import std::collections::map;

fn HashMap{ushort, ProcessInfo}? get_tcp_ipv4(Allocator allocator) => @pool() {
    MibTcpRowOwnerPid[] table = win32::getTcpV4Table(tmem)!;
    HashMap{ushort, ProcessInfo} map;
    map.init(allocator);
    defer catch {
        foreach (value : map.value_iter()) value.free();
        map.free();
    }
    foreach (port : table) {
        ushort raw      = (ushort)(port.dwLocalPort & 0xFFFF);
        ushort realPort = win32::ntohs16(raw);
        @stack_mem(4096; mem) {
            String name = win32::get_process_name(mem, port.dwOwningPid) ?? "(Unknown)";
            map.set(realPort, { .allocator = allocator, .name = name.copy(allocator), .pid = port.dwOwningPid });
        };
    }
    return map;
}