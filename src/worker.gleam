import gleam/erlang/process.{type Name}
import gleam/int
import gleam/io
import gleam/otp/actor
import gleam/otp/factory_supervisor
import gleam/otp/supervision
import gleam/result
import gleam/string
import gleam/time/timestamp
import timer_actor.{type TimerSubject}

pub type Workload {
  Workload(title: String, content: String, timer: TimerSubject)
}

pub type WorkResult {
  WorkResult(title: String, result: Int)
}

pub type WorkerName =
  Name(factory_supervisor.Message(Workload, process.Subject(Message)))

pub type Message {
  Work
}

pub fn start(
  name: WorkerName,
) -> supervision.ChildSpecification(
  factory_supervisor.Supervisor(Workload, process.Subject(Message)),
) {
  factory_supervisor.worker_child(start_worker)
  |> factory_supervisor.named(name)
  |> factory_supervisor.restart_tolerance(10, 1)
  |> factory_supervisor.supervised
}

fn start_worker(
  workload: Workload,
) -> Result(actor.Started(process.Subject(Message)), actor.StartError) {
  io.println("Starting worker " <> workload.title)
  workload
  |> actor.new
  |> actor.on_message(handle_message)
  |> actor.start
  |> result.map(fn(worker) {
    actor.send(worker.data, Work)
    worker
  })
}

fn handle_message(
  workload: Workload,
  _message: Message,
) -> actor.Next(Workload, Message) {
  ["Starting work on ", workload.title, " at ", time(workload.timer)]
  |> string.concat
  |> io.println

  let _ = crash_worker(10, "Crashing before " <> workload.title)

  let result = do_the_real_work(workload.content)

  [
    "Result of ",
    workload.title,
    " at ",
    time(workload.timer),
    " is: ",
    int.to_string(result),
  ]
  |> string.concat
  |> io.println

  let _ = crash_worker(10, "Crashing after " <> workload.title)

  actor.stop()
}

fn crash_worker(frequency: Int, message: String) -> Nil {
  case int.random(frequency) {
    0 -> {
      io.println_error(message)
      panic as message
    }
    _ -> Nil
  }
}

pub fn do_the_real_work(content: String) -> Int {
  process.sleep(500)
  string.length(content)
}

fn time(timer: TimerSubject) -> String {
  timer
  |> actor.call(waiting: 5000, sending: timer_actor.GetDuration(
    timestamp.system_time(),
    _,
  ))
  |> result.unwrap(or: -1)
  |> int.to_string
}
