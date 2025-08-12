import gleam/erlang
import gleam/io
import gleam/string

pub fn main() {
  loop()
}

fn loop() {
  io.print("$ ")

  case erlang.get_line("") {
    Ok(input) -> {
      let cmd = string.trim(input)
      case cmd {
        "exit 0" -> Nil
        // Exit the shell
        _ -> {
          io.println(cmd <> ": command not found")
          loop()
        }
      }
    }
    Error(_) -> {
      io.println("Error reading input")
      loop()
    }
  }
}
