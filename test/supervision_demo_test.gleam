import gleeunit
import supervision_demo

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn serial_test() {
  supervision_demo.work_serial()
}
