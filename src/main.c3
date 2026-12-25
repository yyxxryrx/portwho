module portwho;
import std::io, std::collections::map;
import portwho_core;

fn void help(String name) {
    io::printfn("Usage: %s [OPTIONS] ...<PORT>", name);
    io::printn();
    io::printn("Options:");
    io::printn("\t -h,--help\t\tDisplay this message");
}

fn int main(String[] args) => @pool() {
    String name    = (path::tnew(args[0]) ?? (Path)args[0]).basename();
    ushort[] ports = mem::temp_array(ushort, args.len - 1);
    foreach (index, arg : args[1..]){
        if (arg == "-h" || arg == "--help") {
            help(name);
            return 0;
        }
        ushort? port = arg.to_ushort();
        if (catch e = port) {
            io::eprintfn("error with %d args \"%s\": %s", index + 1, arg, e);
            return 1;
        }
        ports[index] = port;
    }
	if (!ports) {
		io::eprintn("need ports, use --help see more information");
		return 1;
	}
    // io::printn(ports);
    HashMap{ushort, ProcessInfo}? ports_map = portwho_core::get_tcp_ipv4(tmem);
    if (catch e = ports_map) {
        io::eprintfn("err: %s", e);
        return 1;
    }
    int ret = 0;
    foreach (port : ports) {
        if (try process = ports_map[port]){
            io::printfn("%s (PID: %d)", process.name, process.pid);
        } else {
            io::eprintfn("port %d not found", port);
            ret = -1;
        }
    }
    return ret;
}