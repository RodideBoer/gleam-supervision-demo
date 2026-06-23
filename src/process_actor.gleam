import gleam/erlang/process.{type Name, type Subject}
import gleam/io
import gleam/otp/actor.{type StartError, type Started}
import gleam/otp/factory_supervisor
import timer_actor.{type TimerSubject}
import worker.{type WorkerName, type Workload}

pub type ProcessSubject =
  process.Subject(Message)

type Model {
  Model(timer: TimerSubject, worker_name: WorkerName)
}

pub type Message {
  Execute(workload: Workload, reply: Subject(Result(String, String)))
}

pub fn start(
  name: Name(Message),
  timer: TimerSubject,
  worker_name: WorkerName,
) -> Result(Started(Subject(Message)), StartError) {
  io.println("Process Actor starting...")
  Model(timer:, worker_name:)
  |> actor.new
  |> actor.named(name)
  |> actor.on_message(handle_message)
  |> actor.start
}

fn handle_message(model: Model, msg: Message) -> actor.Next(Model, Message) {
  case msg {
    Execute(workload, client) -> {
      let supervisor = factory_supervisor.get_by_name(model.worker_name)
      let start = factory_supervisor.start_child(supervisor, workload)
      case start {
        Ok(_) ->
          process.send(
            client,
            Ok("Worker " <> workload.title <> " start result: started"),
          )
        Error(reason) ->
          process.send(
            client,
            Error(
              "Worker "
              <> workload.title
              <> " not started: "
              <> start_error_to_string(reason),
            ),
          )
      }
      actor.continue(model)
    }
  }
}

fn start_error_to_string(error: StartError) -> String {
  case error {
    actor.InitTimeout -> "Init timeout"
    actor.InitFailed(reason) -> "Init failed: " <> reason
    actor.InitExited(_) -> "Init exited"
  }
}
