import envoy
import gleam/erlang
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/set
import gleam/string
import simplifile as file

pub fn main() {
  command_loop()
}

fn command_loop() -> Nil {
  case erlang.get_line("$ ") {
    Error(erlang.Eof) -> {
      io.println("Error: end of file")
    }
    Error(erlang.NoData) -> {
      io.println("Error: no data")
    }
    Ok(command) -> handle_command(string.trim(command))
  }

  command_loop()
}

@external(erlang, "erlang", "halt")
fn exit(code: Int) -> a

fn handle_command(command: String) -> Nil {
  let #(command, arguments) = case string.split_once(command, " ") {
    Ok(pair) -> pair
    Error(_) -> #(command, "")
  }

  case get_builtin_command(command) {
    Ok(Exit) ->
      case int.parse(arguments) {
        Ok(code) -> exit(code)
        Error(_) -> exit(0)
      }
    Ok(Echo) -> {
      io.println(arguments)
    }
    Ok(Type) ->
      case classify_command(arguments) {
        Builtin -> io.println(arguments <> " is a shell builtin")
        File(path:) -> io.println(arguments <> " is " <> path)
        NotFound -> io.println(arguments <> ": not found")
      }
    Ok(Pwd) ->
      case file.current_directory() {
        Ok(directory) -> io.println(directory)
        Error(_) -> Nil
      }
    Error(_) -> {
      case find_command_in_path(command) {
        Ok(_) -> io.print(run_command(command, arguments))
        Error(Nil) -> io.println(command <> ": command not found")
      }
    }
  }
}

@external(erlang, "app_ffi", "run_command")
fn run_command(command: String, arguments: String) -> String

type CommandKind {
  Builtin
  File(path: String)
  NotFound
}

type Builtin {
  Exit
  Echo
  Type
  Pwd
}

fn get_builtin_command(command: String) -> Result(Builtin, Nil) {
  case command {
    "exit" -> Ok(Exit)
    "echo" -> Ok(Echo)
    "type" -> Ok(Type)
    "pwd" -> Ok(Pwd)
    _ -> Error(Nil)
  }
}

fn classify_command(command: String) -> CommandKind {
  case get_builtin_command(command) {
    Ok(_) -> Builtin
    Error(_) ->
      case find_command_in_path(command) {
        Ok(path) -> File(path:)
        Error(Nil) -> NotFound
      }
  }
}

fn find_command_in_path(command: String) -> Result(String, Nil) {
  let path = envoy.get("PATH") |> result.unwrap("") |> string.split(":")
  use directory <- list.find_map(path)
  case file.read_directory(directory) {
    Ok(items) ->
      case list.contains(items, command) {
        False -> Error(Nil)
        True -> {
          let path = directory <> "/" <> command
          case file_has_executable_permissions(path) {
            True -> Ok(path)
            False -> Error(Nil)
          }
        }
      }
    Error(_) -> Error(Nil)
  }
}

fn file_has_executable_permissions(path: String) -> Bool {
  case path |> file.file_info |> result.map(file.file_info_permissions) {
    Ok(permissions) -> set.contains(permissions.user, file.Execute)
    Error(_) -> False
  }
}