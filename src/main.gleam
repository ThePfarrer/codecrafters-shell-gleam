import gleam/erlang
import gleam/io
import gleam/string

pub fn main() {
  shell_loop()
}

fn shell_loop() {
  io.print("$ ")

  case erlang.get_line("") {
    Ok(input) -> {
      let cmd =
        input
        |> string.trim()
        |> string.split(on: " ")

      case cmd {
        [] -> shell_loop()
        ["type", builtin] -> type_builtin(builtin)
        // Exit the shell
        ["exit", ..] -> Nil
        // Print to the shell
        ["echo", ..rest] -> {
          io.println(string.join(rest, with: " "))
          shell_loop()
        }
        [other, ..] -> {
          io.println(other <> ": command not found")
          shell_loop()
        }
      }
    }
    Error(_) -> {
      io.println("Error reading input")
      shell_loop()
    }
  }
}

fn type_builtin(s: String) {
  case s {
    "exit" | "echo" | "type" -> io.println(s <> " is a shell builtin")
    _ -> io.println(s <> ": not found")
  }
  shell_loop()
}
