//// A dependency that calls Erlang only still compiles to JavaScript and
//// fails at the call: these tests are the guard.

import gleam/int
import gleam/list
import gleam/string
import gleeunit
import simulation

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn every_read_of_the_demo_line_answers_test() {
  let assert Ok(Nil) = simulation.start(simulation.full_team())
  [
    "/api/demands", "/api/andons", "/api/line", "/api/backlog",
    "/api/team-members", "/api/team-members/pe-ines/next", "/api/design",
    "/api/labels", "/api/calendar", "/api/measures", "/api/line-changes",
    "/api/measures/weeks",
  ]
  |> list.each(fn(path) {
    assert simulation.call("GET", path, "", "pe-ines").0 == 200
  })
}

pub fn a_team_member_does_the_flow_test() {
  let assert Ok(Nil) = simulation.start(simulation.full_team())
  let pull = "{\"station\": \"ws-analysis\"}"
  assert simulation.call("POST", "/api/pull", pull, "pe-ines").0 == 200
  assert simulation.call("POST", "/api/andon", pull, "pe-ines").0 == 204
}

pub fn a_team_member_acts_only_as_themselves_test() {
  let assert Ok(Nil) = simulation.start(simulation.full_team())
  let as_bob = "{\"station\": \"ws-analysis\", \"teamMember\": \"pe-bob\"}"
  assert simulation.call("POST", "/api/pull", as_bob, "pe-ines").0 == 403
  assert simulation.call("PUT", "/api/design", "{}", "pe-ines").0 == 403
}

pub fn an_empty_start_leaves_one_team_member_test() {
  let assert Ok(Nil) = simulation.start_empty()
  let #(status, body) = simulation.call("GET", "/api/team-members", "", "")
  assert status == 200
  assert string.contains(body, "Team Member 1")
}

pub fn every_demo_line_has_one_team_member_per_player_test() {
  use team_size <- list.each(simulation.team_sizes())
  let assert Ok(Nil) = simulation.start(team_size)
  let #(status, body) = simulation.call("GET", "/api/team-members", "", "")
  assert status == 200
  assert string.split(body, "\"id\":\"pe-") |> list.length == team_size + 1
    as int.to_string(team_size)
}

pub fn every_read_of_every_demo_line_answers_test() {
  use team_size <- list.each(simulation.team_sizes())
  let assert Ok(Nil) = simulation.start(team_size)
  [
    "/api/demands", "/api/andons", "/api/line", "/api/backlog",
    "/api/team-members", "/api/team-members/pe-tom/next", "/api/design",
    "/api/labels", "/api/calendar", "/api/measures", "/api/line-changes",
    "/api/measures/weeks",
  ]
  |> list.each(fn(path) {
    assert simulation.call("GET", path, "", "pe-tom").0 == 200
      as { int.to_string(team_size) <> " " <> path }
  })
}

pub fn an_unknown_team_size_is_refused_test() {
  let assert Error(_) = simulation.start(11)
}

pub fn every_demo_line_is_a_design_line_saves_test() {
  use team_size <- list.each(simulation.team_sizes())
  let assert Ok(Nil) = simulation.start(team_size)
  let assert #(200, design) = simulation.call("GET", "/api/design", "", "")
  let #(status, body) = simulation.call("PUT", "/api/design", design, "")
  assert status < 300 as { int.to_string(team_size) <> " " <> body }
}

pub fn every_team_member_of_every_demo_line_has_a_next_thing_test() {
  use team_size <- list.each(simulation.team_sizes())
  let assert Ok(Nil) = simulation.start(team_size)
  ["pe-ines", "pe-bob", "pe-tom"]
  |> list.each(fn(team_member) {
    let path = "/api/team-members/" <> team_member <> "/next"
    assert simulation.call("GET", path, "", team_member).0 == 200
      as { int.to_string(team_size) <> " " <> team_member }
  })
}

pub fn analysis_pulls_in_every_demo_line_test() {
  use team_size <- list.each(simulation.team_sizes())
  let assert Ok(Nil) = simulation.start(team_size)
  let pull = "{\"station\": \"ws-analysis\"}"
  let #(status, body) = simulation.call("POST", "/api/pull", pull, "pe-ines")
  assert status == 200 as { int.to_string(team_size) <> " " <> body }
}

/// In the small Lines, Bob does not lead the Work Station he works in: his
/// Andon calls another Team Member, who works there too.
pub fn a_small_line_calls_a_second_person_to_an_andon_test() {
  [
    #(3, "ws-dev", "pe-ines"),
    #(4, "ws-web", "pe-ines"),
    #(5, "ws-web", "pe-sofia"),
    #(6, "ws-web", "pe-sofia"),
  ]
  |> list.each(fn(line) {
    let #(team_size, station, team_leader) = line
    let assert Ok(Nil) = simulation.start(team_size)
    let raise = "{\"station\": \"" <> station <> "\"}"
    assert simulation.call("POST", "/api/andon", raise, "pe-bob").0 == 204
      as int.to_string(team_size)
    let close = fn(team_member) {
      "{\"station\": \""
      <> station
      <> "\", \"teamMember\": \""
      <> team_member
      <> "\"}"
    }
    assert simulation.call(
        "POST",
        "/api/andon/close",
        close("pe-bob"),
        "pe-bob",
      ).0
      >= 400
      as int.to_string(team_size)
    let #(status, body) =
      simulation.call(
        "POST",
        "/api/andon/close",
        close(team_leader),
        team_leader,
      )
    assert status == 204 as { int.to_string(team_size) <> " " <> body }
  })
}
