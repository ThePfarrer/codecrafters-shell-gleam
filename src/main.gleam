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
      let cmd =
        input
        |> string.trim()
        |> string.split(on: " ")

      case cmd {
        [] -> loop()
        ["exit", ..] -> Nil
        // Exit the shell
        ["echo", ..rest] -> {
          io.println(string.join(rest, with: " "))
          loop()
        }
        [other, ..] -> {
          io.println(other <> ": command not found")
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
