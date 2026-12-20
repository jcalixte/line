import bluebin

pub fn top_level_routes_keep_their_path_test() {
  assert bluebin.route_template(["api", "health"]) == "/api/health"
  assert bluebin.route_template(["api", "account"]) == "/api/account"
  assert bluebin.route_template(["api", "invitations"]) == "/api/invitations"
  assert bluebin.route_template(["api", "workspaces"]) == "/api/workspaces"
  assert bluebin.route_template(["api", "lines"]) == "/api/lines"
  assert bluebin.route_template(["api", "holidays", "countries"])
    == "/api/holidays/countries"
}

pub fn holiday_year_and_country_stay_out_of_route_test() {
  assert bluebin.route_template(["api", "holidays", "2026", "FR"])
    == "/api/holidays/{year}/{country}"
}

pub fn line_id_stays_out_of_route_test() {
  assert bluebin.route_template(["api", "lines", "l-7f3a9c"])
    == "/api/lines/{line}"
  assert bluebin.route_template([
      "api",
      "lines",
      "l-7f3a9c",
      "backlog",
      "urgent",
    ])
    == "/api/lines/{line}/backlog/urgent"
}

pub fn owner_and_line_stay_out_of_workspace_route_test() {
  assert bluebin.route_template([
      "api", "w", "alice-42", "lines", "l-7f3a9c", "design",
    ])
    == "/api/w/{owner}/lines/{line}/design"
}

pub fn owner_and_line_stay_out_of_shared_route_test() {
  assert bluebin.route_template(["api", "s", "alice-42", "lines", "l-7f3a9c"])
    == "/api/s/{owner}/lines/{line}"
  assert bluebin.route_template([
      "api", "s", "alice-42", "lines", "l-7f3a9c", "line",
    ])
    == "/api/s/{owner}/lines/{line}/line"
}

pub fn demand_id_stays_out_of_route_test() {
  assert bluebin.route_template(["api", "demands", "d-91b2", "code"])
    == "/api/demands/{demand}/code"
  assert bluebin.route_template([
      "api", "lines", "l-7f3a9c", "demands", "d-91b2", "code",
    ])
    == "/api/lines/{line}/demands/{demand}/code"
}

pub fn team_member_stays_out_of_route_test() {
  assert bluebin.route_template(["api", "team-members", "Bob Martin", "next"])
    == "/api/team-members/{team_member}/next"
}

pub fn step_position_stays_out_of_route_test() {
  assert bluebin.route_template(["api", "steps", "3"])
    == "/api/steps/{position}"
}

pub fn legacy_first_line_routes_test() {
  assert bluebin.route_template(["api"]) == "/api"
  assert bluebin.route_template(["api", "sharing"]) == "/api/sharing"
  assert bluebin.route_template(["api", "measures", "weeks"])
    == "/api/measures/weeks"
}

pub fn unknown_path_is_unmatched_test() {
  assert bluebin.route_template(["api", "nope", "a1b2c3"]) == "unmatched"
  assert bluebin.route_template(["api", "lines", "l-7f3a9c", "nope"])
    == "unmatched"
  assert bluebin.route_template(["index.html"]) == "unmatched"
}
