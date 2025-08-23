import envoy
import gleam/erlang
import gleam/erlang/charlist
import gleam/io
import gleam/list
import gleam/result
import gleam/set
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

// Parse input into structured commands
fn parse_command(input: String) -> Result(Command, Nil) {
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
) -> Result(String, Nil) {
  find_in_directories(program, path_dirs)
}

fn find_in_directories(
  program: String,
  dirs: List(String),
) -> Result(String, Nil) {
  use dir <- list.find_map(dirs)
  case simplifile.read_directory(dir) {
    Ok(contents) ->
      case list.contains(contents, program) {
        False -> Error(Nil)
        True -> {
          let full_path = dir <> "/" <> program
          case file_has_executable_permissions(full_path) {
            True -> Ok(full_path)
            False -> Error(Nil)
          }
        }
      }
    Error(_) -> Error(Nil)
  }
}

fn file_has_executable_permissions(path: String) -> Bool {
  case
    path |> simplifile.file_info |> result.map(simplifile.file_info_permissions)
  {
    Ok(permissions) -> set.contains(permissions.user, simplifile.Execute)
    Error(_) -> False
  }
}

// Excute commands
fn execute_command(cmd: Command, path_dirs: List(String)) -> Nil {
  case cmd {
    Exit -> Nil

    Pwd -> {
      let command = charlist.from_string("pwd")
      io.print(os_cmd(command))
    }

    Echo(args) -> {
      io.println(args)
    }

    Type(program) -> {
      case is_builtin(program) {
        True -> {
          io.println(program <> " is a shell builtin")
        }
        False -> {
          case find_executable(program, path_dirs) {
            Ok(path) -> {
              io.println(program <> " is " <> path)
            }
            Error(_) -> {
              io.println(program <> ": not found")
            }
          }
        }
      }
    }

    Execute(program) -> {
      case string.split(program, " ") {
        [] -> Nil
        [executable, ..] ->
          case find_executable(executable, path_dirs) {
            Ok(_) -> {
              let command = charlist.from_string(program)
              io.print(os_cmd(command))
            }
            Error(_) -> {
              io.println(executable <> ": command not found")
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
          execute_command(cmd, path_dirs)
          shell_loop(path_dirs)
        }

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
