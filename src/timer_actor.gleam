import gleam/erlang/process.{type Name, type Subject}
import gleam/io
import gleam/otp/actor.{type StartError, type Started}
import gleam/time/duration
import gleam/time/timestamp.{type Timestamp}

pub type TimerSubject =
  process.Subject(Message)

pub opaque type Model {
  None
  Started(start: Timestamp)
}

pub type Message {
  Start(now: Timestamp)
  GetDuration(now: Timestamp, reply: Subject(Result(Int, TimerError)))
}

pub opaque type TimerError {
  TimerNotStarted
}

pub fn start(
  name: Name(Message),
) -> Result(Started(Subject(Message)), StartError) {
  io.println("Timer Actor starting...")
  None
  |> actor.new
  |> actor.named(name)
  |> actor.on_message(handle_message)
  |> actor.start
}

fn handle_message(model: Model, msg: Message) -> actor.Next(Model, Message) {
  case msg {
    Start(now) -> {
      case model {
        None -> {
          actor.continue(Started(now))
        }
        _ -> actor.continue(model)
      }
    }
    GetDuration(now, client) -> {
      case model {
        None -> {
          process.send(client, Error(TimerNotStarted))
          actor.continue(model)
        }
        Started(start) -> {
          process.send(client, Ok(duration(start, now)))
          actor.continue(model)
        }
      }
    }
  }
}

fn duration(from: Timestamp, to: Timestamp) -> Int {
  from
  |> timestamp.difference(to)
  |> duration.to_milliseconds
}
