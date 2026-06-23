# supervision_demo

[![Package Version](https://img.shields.io/hexpm/v/supervision_demo)](https://hex.pm/packages/supervision_demo)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/supervision_demo/)

This is my demo project where I wanted to use the OTP framework to simulate doing concurrent tasks and
communication between processes in a supervision tree.

The supervision tree has the following parts:
* Main static supervisor - supervises the other parts
* Worker factory supervisor - supervisor for spawning actors that do the 'real' work
* Timer actor - Keeps the time running and answers with the duration since the start message
* Process actor - Main process that receives the work to be done and delegates to the workers


## Development

```sh
gleam run   # Run the project
gleam test  # Run the tests
```
