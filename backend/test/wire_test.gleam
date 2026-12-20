import simplifile
import typebridge

const regenerate =
  "run gleam run -m typebridge -- src/bluebin/wire.gleam src/bluebin/wire_json.gleam ../src/wire.ts"

pub fn written_files_match_wire_gleam_test() {
  let assert Ok(source) = simplifile.read("src/bluebin/wire.gleam")
  let assert Ok(generated) = typebridge.generate(source, "bluebin/wire")
  let assert Ok(gleam) = simplifile.read("src/bluebin/wire_json.gleam")
  let assert Ok(typescript) = simplifile.read("../src/wire.ts")
  assert gleam == generated.gleam as regenerate
  assert typescript == generated.typescript as regenerate
}
