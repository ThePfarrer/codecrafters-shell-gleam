import envoy
import gleam/erlang
import gleam/erlang/charlist
import gleam/io
import gleam/list
import gleam/string
import simplifile

@external(erlang, "os", "cmd")
fn os_cmd(command: charlist.Charlist) -> String

// Custom types for better error handling
pub type Command {
  Exit
  Pwd
  Echo(args: String)
  Type(program: String)
  Execute(program: String)
}

pub type ShellError {
  CommandNotFound(String)
  InputError
  FileSystemError
}

// Parse input into structured commands
fn parse_command(input: String) -> Result(Command, ShellError) {
  case string.trim(input) {
    "exit" <> _ -> Ok(Exit)
    "pwd" -> Ok(Pwd)
    "echo " <> args -> Ok(Echo(args))
    "type " <> program -> Ok(Type(program))
    command -> Ok(Execute(command))
  }
}

// Check if command is a builtin
fn is_builtin(program: String) -> Bool {
  case program {
    "exit" | "echo" | "type" | "pwd" -> True
    _ -> False
  }
}

// Find executable in PATH
fn find_executable(
  program: String,
  path_dirs: List(String),
) -> Result(String, ShellError) {
  find_in_directories(program, path_dirs)
}

fn find_in_directories(
  program: String,
  dirs: List(String),
) -> Result(String, ShellError) {
  case dirs {
    [] -> Error(CommandNotFound(program))
    [dir, ..rest] -> {
      let full_path = dir <> "/" <> program
      case simplifile.is_file(full_path) {
        Ok(True) -> Ok(full_path)
        Ok(False) -> find_in_directories(program, rest)
        Error(_) -> find_in_directories(program, rest)
      }
    }
  }
}

// Excute commands
fn execute_command(
  cmd: Command,
  path_dirs: List(String),
) -> Result(Nil, ShellError) {
  case cmd {
    Exit -> Ok(Nil)

    Pwd -> {
      let command = charlist.from_string("pwd")
      io.print(os_cmd(command))
      Ok(Nil)
    }

    Echo(args) -> {
      io.println(args)
      Ok(Nil)
    }

    Type(program) -> {
      case is_builtin(program) {
        True -> {
          io.println(program <> " is a shell builtin")
          Ok(Nil)
        }
        False -> {
          case find_executable(program, path_dirs) {
            Ok(path) -> {
              io.println(program <> " is " <> path)
              Ok(Nil)
            }
            Error(CommandNotFound(_)) -> {
              io.println(program <> ": not found")
              Ok(Nil)
            }
            Error(err) -> Error(err)
          }
        }
      }
    }

    Execute(program) -> {
      case string.split(program, " ") {
        [] -> Ok(Nil)
        [executable, ..] ->
          case find_executable(executable, path_dirs) {
            Ok(_) -> {
              let command = charlist.from_string(program)
              io.print(os_cmd(command))
              Ok(Nil)
            }
            Error(_) -> {
              io.println(executable <> ": not found")
              Ok(Nil)
            }
          }
      }
    }
  }
}

// Main shell loop
fn shell_loop(path_dirs: List(String)) {
  io.print("$ ")

  case erlang.get_line("") {
    Ok(input) -> {
      case parse_command(input) {
        Ok(Exit) -> Nil

        Ok(cmd) -> {
          case execute_command(cmd, path_dirs) {
            Ok(_) -> shell_loop(path_dirs)
            Error(InputError) -> {
              io.println("Input error")
              shell_loop(path_dirs)
            }
            Error(FileSystemError) -> {
              io.println("File system error")
              shell_loop(path_dirs)
            }
            Error(CommandNotFound(program)) -> {
              io.println(program <> ": command not found")
              shell_loop(path_dirs)
            }
          }
        }

        Error(InputError) -> shell_loop(path_dirs)
        Error(err) -> {
          io.println("Error: " <> string.inspect(err))
        }
      }
    }
    Error(_) -> {
      io.println("Error reading input")
      shell_loop(path_dirs)
    }
  }
}

// Get PATH directories
fn get_path_directories() -> List(String) {
  case envoy.get("PATH") {
    Ok(path) ->
      path
      |> string.split(":")
      |> list.sort(string.compare)
    Error(_) -> []
  }
}

pub fn main() {
  let paths_dirs = get_path_directories()
  shell_loop(paths_dirs)
}
