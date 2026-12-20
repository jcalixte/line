# bluebin

[![Package Version](https://img.shields.io/hexpm/v/bluebin)](https://hex.pm/packages/bluebin)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/bluebin/)

```sh
gleam add bluebin@1
```

```gleam
import bluebin

pub fn main() -> Nil {
  // TODO: An example of the project in use
}
```

Further documentation can be found at <https://hexdocs.pm/bluebin>.

## Development

```sh
gleam run   # Run the project
gleam test  # Run the tests
```

JSON shapes live in `src/bluebin/wire.gleam`. After a change, write the JSON
encoders, decoders and TS types with
[typebridge](https://hex.pm/packages/typebridge):

```sh
gleam run -m typebridge -- src/bluebin/wire.gleam src/bluebin/wire_json.gleam ../src/wire.ts
```

A type whose name ends in `Input` is a request body and gets a decoder.
