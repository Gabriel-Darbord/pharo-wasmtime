//! A program that tries each thing that WASI 0.2 can give, one for each argument, and prints
//! what it got. The tests of the sandbox run it with and without the thing.

use std::io::{Read, Write};
use std::net::{TcpListener, TcpStream, ToSocketAddrs, UdpSocket};
use std::time::{Duration, Instant, SystemTime};
use std::{env, fs, io, process, thread};

fn main() {
    for action in env::args().skip(1) {
        let mut words = action.splitn(3, ' ');
        let name = words.next().unwrap_or("");
        let first = words.next().unwrap_or("");
        let second = words.next().unwrap_or("");
        match run(name, first, second) {
            Ok(text) => println!("{name}: {text}"),
            Err(error) => println!("{name} refused: {:?}", error.kind()),
        }
    }
}

fn run(name: &str, first: &str, second: &str) -> io::Result<String> {
    Ok(match name {
        "name" => env::args().next().unwrap_or("none".into()),
        "arguments" => env::args().count().to_string(),
        "environment" => env::vars().map(|(key, value)| format!("{key}={value} ")).collect(),
        "input" => {
            let mut text = String::new();
            io::stdin().read_to_string(&mut text)?;
            text
        }
        "error" => {
            eprintln!("{first}");
            "written".into()
        }
        "print" => {
            // Some lines of 1 KB, each written on its own.
            let line = [b"x".repeat(1023), b"\n".to_vec()].concat();
            for _ in 0..first.parse().unwrap_or(1) {
                io::stdout().write_all(&line)?;
            }
            "written".into()
        }
        "folders" => wasip2::filesystem::preopens::get_directories()
            .iter()
            .map(|(_, path)| format!("{path} "))
            .collect(),
        "list" => {
            let mut names = fs::read_dir(first)?
                .map(|entry| Ok(entry?.file_name().to_string_lossy().into_owned()))
                .collect::<io::Result<Vec<_>>>()?;
            names.sort();
            names.join(" ")
        }
        "read" => fs::read_to_string(first)?,
        "read-often" => {
            let mut size = 0;
            for _ in 0..second.parse().unwrap_or(1) {
                size += fs::read(first)?.len();
            }
            size.to_string()
        }
        "write" => {
            fs::write(first, second)?;
            "written".into()
        }
        "delete" => {
            fs::remove_file(first)?;
            "deleted".into()
        }
        "make" => {
            fs::create_dir(first)?;
            "made".into()
        }
        "rename" => {
            fs::rename(first, second)?;
            "renamed".into()
        }
        "time" => SystemTime::now()
            .duration_since(SystemTime::UNIX_EPOCH)
            .map_err(io::Error::other)?
            .as_secs()
            .to_string(),
        "sleep" => {
            let start = Instant::now();
            thread::sleep(Duration::from_millis(first.parse().unwrap_or(0)));
            start.elapsed().as_millis().to_string()
        }
        "random" => wasip2::random::random::get_random_bytes(8)
            .iter()
            .map(|byte| format!("{byte:02x}"))
            .collect(),
        "terminal" => wasip2::cli::terminal_stdout::get_terminal_stdout().is_some().to_string(),
        "connect" => {
            TcpStream::connect(first)?;
            "connected".into()
        }
        "listen" => TcpListener::bind(first)?.local_addr()?.to_string(),
        "send" => UdpSocket::bind("0.0.0.0:0")?.send_to(b"hello", first)?.to_string(),
        "sockets" => {
            // Without a network, a socket must not even exist.
            use wasip2::sockets::network::IpAddressFamily::Ipv4;
            let tcp = wasip2::sockets::tcp_create_socket::create_tcp_socket(Ipv4);
            let udp = wasip2::sockets::udp_create_socket::create_udp_socket(Ipv4);
            let name = |error: Option<wasip2::sockets::network::ErrorCode>| {
                error.map_or("made".into(), |code| code.name().to_string())
            };
            format!("{} {}", name(tcp.err()), name(udp.err()))
        }
        "resolve" => format!("{:?}", first.to_socket_addrs()?.collect::<Vec<_>>()),
        "exit" => process::exit(first.parse().unwrap_or(1)),
        "panic" => panic!("{first}"),
        "turn" => loop {
            std::hint::black_box(0);
        },
        _ => "unknown".into(),
    })
}
