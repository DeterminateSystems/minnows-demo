use std::thread;
use std::time::Duration;

fn main() {
    loop {
        println!("Hello, Minnows!");
        thread::sleep(Duration::from_secs(2));
    }
}
