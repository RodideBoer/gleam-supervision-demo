import gleam/erlang/process
import gleam/int
import gleam/io
import gleam/otp/actor
import gleam/otp/static_supervisor
import gleam/otp/supervision
import gleam/string
import gleam/time/duration
import gleam/time/timestamp.{type Timestamp}
import process_actor
import timer_actor
import worker

pub fn main() -> Nil {
  let _ = work_concurrent()
  process.sleep_forever()
}

pub fn work_concurrent() -> Nil {
  //
  // Timer Actor that accepts a start (and saves current time / or gets it from outside)
  //  - Accepts an end call and reports on the time spent
  //  - Maybe accepts calls for the current duration so other processes can use it to print
  //
  // Factory supervisor that spawns workers for the actual 'work'
  //  - What will the actual work be?
  //  - Workers should sometimes panic (randomly), but all the work still need to get done
  //  - Should accept multiple messages
  //
  // Supervised handler/starter
  //  - Accepts work that need to be done and asks the factory to start a child to do the work
  //
  // Starter function that starts the supervision tree
  //  - Returns with anough info (Model) to ask to do the work
  //
  // After starting, we loop through some work that needs to be done and pass each workload to the handler
  //  - In a real situation we would handle some external requests to do this
  //  - Maybe we can use tests for this as well
  //
  // Also do the actual work sequentially to measure the performance gains.
  //

  let worker_name = process.new_name("worker")
  let worker = worker.start(worker_name)

  let timer_name = process.new_name("timer")
  let timer_subject = process.named_subject(timer_name)
  let timer =
    supervision.supervisor(run: fn() { timer_actor.start(timer_name) })

  let process_name = process.new_name("process")
  let process_subject = process.named_subject(process_name)
  let process =
    supervision.supervisor(run: fn() {
      process_actor.start(process_name, timer_subject, worker_name)
    })

  let assert Ok(_) =
    static_supervisor.new(static_supervisor.RestForOne)
    |> static_supervisor.add(worker)
    |> static_supervisor.add(timer)
    |> static_supervisor.add(process)
    |> static_supervisor.start()

  actor.send(timer_subject, timer_actor.Start(timestamp.system_time()))

  let _ =
    loop(20, fn(counter) {
      let title = "Workload " <> int.to_string(counter)
      let content = "Content " <> int.to_string(int.random(1_000_000_000))
      let workload = worker.Workload(title:, content:, timer: timer_subject)
      let result =
        process_subject
        |> actor.call(waiting: 5000, sending: process_actor.Execute(workload, _))
      case result {
        Ok(msg) -> io.println(msg)
        Error(msg) -> io.println(msg)
      }
    })
}

pub fn work_serial() -> Nil {
  let start = timestamp.system_time()

  let _ =
    loop(20, fn(counter) {
      let title = "Workload " <> int.to_string(counter)
      let content = "Content " <> int.to_string(int.random(1_000_000_000))
      let result = worker.do_the_real_work(content)

      [
        "Result of ",
        title,
        " at ",
        time(start, timestamp.system_time()),
        " is: ",
        int.to_string(result),
      ]
      |> string.concat
      |> io.println
    })
}

fn time(from: Timestamp, to: Timestamp) -> String {
  from
  |> timestamp.difference(to)
  |> duration.to_milliseconds
  |> int.to_string
}

fn loop(count: Int, fun: fn(Int) -> Nil) {
  case count <= 0 {
    True -> Nil
    _ -> {
      let _ = fun(count)
      loop(count - 1, fun)
    }
  }
}
