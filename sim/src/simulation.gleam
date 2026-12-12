import bluebin
import bluebin/access
import bluebin/db
import bluebin/demo
import gleam/http
import gleam/http/request
import gleam/result
import sqlight
import wisp/simulate

/// The `node:sqlite` stand-in of the SPA keeps one in-memory database per
/// name, so every connection of the routes opens this same Line.
const database = "simulation"

/// Loads the demo data on a Line for `team_size` Team Members, one of
/// `team_sizes`.
pub fn start(team_size: Int) -> Result(Nil, String) {
  restart(db.reset(_, team_size))
}

/// Leaves one Work Station and one Team Member.
pub fn start_empty() -> Result(Nil, String) {
  restart(db.reset_empty)
}

pub fn team_sizes() -> List(Int) {
  demo.team_sizes
}

pub fn full_team() -> Int {
  demo.full_team
}

fn restart(
  load: fn(sqlight.Connection) -> Result(Nil, sqlight.Error),
) -> Result(Nil, String) {
  db.with_connection_at(database, fn(connection) {
    use _ <- result.try(db.prepare(connection, db.Demo))
    load(connection)
  })
  |> result.map_error(fn(error: sqlight.Error) { error.message })
}

/// An empty `team_member` calls as the owner.
pub fn call(
  method: String,
  path: String,
  body: String,
  team_member: String,
) -> #(Int, String) {
  case http.parse_method(method) {
    Error(Nil) -> #(405, "")
    Ok(method) -> {
      let role = case team_member {
        "" -> access.Owner
        _ -> access.Member(team_member)
      }
      let response =
        simulate.request(method, path)
        |> simulate.string_body(body)
        |> request.set_header("content-type", "application/json")
        |> bluebin.simulate(role, database)
      #(response.status, simulate.read_body(response))
    }
  }
}
