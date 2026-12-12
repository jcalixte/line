//// The demo Lines: the same Demands, on a Line sized for each Team.
////
//// Every Line starts at `ws-analysis`, led by Inès, so a Piece in the flow
//// left the Backlog on a pull of Analysis. A Work Station never holds more
//// Kanbans than it has Blue Bins left once its Pieces in hand and in its Blue
//// Bins are counted.

import gleam/int
import gleam/list
import gleam/string

/// The Team sizes a demo Line comes in, from a small team to the full one.
pub const team_sizes = [3, 4, 5, 6, 7, 8, 9, 10]

pub const full_team = 10

/// Places the Team, the Work Stations and the Pieces in the flow, after the
/// Demands are in.
pub fn line_sql(team_size: Int) -> Result(String, Nil) {
  case team_size {
    3 -> Ok(three_sql <> history_sql(three_history))
    4 -> Ok(four_sql <> history_sql(four_history))
    5 -> Ok(five_sql <> history_sql(five_history))
    6 -> Ok(six_sql <> history_sql(six_history))
    7 -> Ok(full_sql <> seven_trim_sql <> history_sql(full_history))
    8 -> Ok(full_sql <> eight_trim_sql <> history_sql(full_history))
    9 -> Ok(full_sql <> nine_trim_sql <> history_sql(full_history))
    10 -> Ok(full_sql <> history_sql(full_history))
    _ -> Error(Nil)
  }
}

/// How each deployed Piece crossed the Line, in hours before its Deployment.
type History {
  History(
    /// The trunk: `(hours, kind, station, from station)`.
    steps: List(#(Int, String, String, String)),
    /// One chain per Branch: `(branch, hours, kind, station, from station)`.
    branch_steps: List(#(String, Int, String, String, String)),
  )
}

/// Analysis → Development → QA, no Split. Inès leads the three Work Stations
/// and works in each, so an Andon at Development or QA calls a second person.
const three_sql =
  "
insert into team_member (id, name) values
  ('pe-ines', 'Inès'), ('pe-bob', 'Bob'), ('pe-tom', 'Tom');

insert into work_station (id, name, position, branch, blue_bins, team_leader) values
  ('ws-analysis', 'Analysis',    1, null, 2, 'pe-ines'),
  ('ws-dev',      'Development', 2, null, 2, 'pe-ines'),
  ('ws-qa',       'QA',          3, null, 2, 'pe-ines');

insert into station_team_member (station_id, team_member_id) values
  ('ws-analysis', 'pe-ines'),
  ('ws-dev', 'pe-bob'), ('ws-dev', 'pe-ines'),
  ('ws-qa', 'pe-tom'), ('ws-qa', 'pe-ines');

update piece set station_id = 'ws-analysis', assignee = 'pe-ines',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 hour')
 where id = 'p-billing-2';

-- CHK-9 waits in Development's Blue Bin for QA to pull it.
update piece set state = 'in_bin', station_id = 'ws-dev',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-4 hour')
 where id = 'p-checkout-9';
update piece set station_id = 'ws-dev', assignee = 'pe-bob',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-6 hour')
 where id = 'p-checkout-8';
update piece set station_id = 'ws-qa', assignee = 'pe-tom',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour')
 where id = 'p-offline-4';
update piece set state = 'backlog' where id = 'p-offline-5';

insert into kanban (id, station_id) values
  ('kb-analysis-1', 'ws-analysis'),
  ('kb-qa-1', 'ws-qa');

-- QA found a defect in OFF-4; the Rework is against the Work Station that
-- made it.
insert into rework (id, piece_id, station_id, description, opened_at)
values ('rw-1', 'p-offline-4', 'ws-dev',
        'Sync retries lose the last edit when the tunnel drops',
        strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'));
"

const three_history =
  History(
    steps: [
      #(60, "piece_pulled", "ws-analysis", ""),
      #(54, "piece_put_in_blue_bin", "ws-analysis", ""),
      #(50, "piece_pulled", "ws-dev", "ws-analysis"),
      #(32, "piece_put_in_blue_bin", "ws-dev", ""),
      #(28, "piece_pulled", "ws-qa", "ws-dev"),
      #(20, "piece_put_in_blue_bin", "ws-qa", ""),
    ],
    branch_steps: [],
  )

/// Analysis → Web | Mobile → QA: the smallest Line with a Split and an
/// Assembly. Inès leads Analysis and Web, Tom leads QA and Mobile, and each
/// works in the Work Stations they lead.
const four_sql = "
insert into team_member (id, name) values
  ('pe-ines', 'Inès'), ('pe-bob', 'Bob'), ('pe-alice', 'Alice'), ('pe-tom', 'Tom');

insert into work_station (id, name, position, branch, blue_bins, team_leader) values
  ('ws-analysis', 'Analysis', 1, null,     2, 'pe-ines'),
  ('ws-web',      'Web',      2, 'Web',    2, 'pe-ines'),
  ('ws-mobile',   'Mobile',   2, 'Mobile', 2, 'pe-tom'),
  ('ws-qa',       'QA',       3, null,     2, 'pe-tom');

insert into station_team_member (station_id, team_member_id) values
  ('ws-analysis', 'pe-ines'),
  ('ws-web', 'pe-bob'), ('ws-web', 'pe-ines'),
  ('ws-mobile', 'pe-alice'), ('ws-mobile', 'pe-tom'),
  ('ws-qa', 'pe-tom');

-- No Work Station sits between Analysis and the Split: CHK-9 waits its turn.
update piece set state = 'backlog' where id = 'p-checkout-9';
" <> small_split_flow_sql <> "
insert into kanban (id, station_id) values
  ('kb-analysis-1', 'ws-analysis'),
  ('kb-web-1', 'ws-web'),
  ('kb-mobile-1', 'ws-mobile'),
  ('kb-qa-1', 'ws-qa');
"

/// CHK-8 is split between Web and Mobile; OFF-4 is assembled and in QA's
/// hands.
const small_split_flow_sql =
  "
update piece set station_id = 'ws-analysis', assignee = 'pe-ines',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 hour')
 where id = 'p-billing-2';
update piece set state = 'backlog' where id = 'p-offline-5';

update piece set state = 'split', station_id = null,
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 day')
 where id = 'p-checkout-8';

insert into piece (id, demand_id, reference, number, state, station_id, assignee,
                   since, parent_id, branch) values
  ('p-checkout-8-web', 'd-checkout', '', 8, 'in_flow', 'ws-web', 'pe-bob',
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-6 hour'), 'p-checkout-8', 'Web'),
  ('p-checkout-8-mobile', 'd-checkout', '', 8, 'in_bin', 'ws-mobile', null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-2 hour'), 'p-checkout-8', 'Mobile'),
  ('p-offline-4-web', 'd-offline', '', 4, 'assembled', null, null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'), 'p-offline-4', 'Web'),
  ('p-offline-4-mobile', 'd-offline', '', 4, 'assembled', null, null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'), 'p-offline-4', 'Mobile');

update piece set station_id = 'ws-qa', assignee = 'pe-tom',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour')
 where id = 'p-offline-4';
"

const four_history =
  History(
    steps: [
      #(70, "piece_pulled", "ws-analysis", ""),
      #(64, "piece_put_in_blue_bin", "ws-analysis", ""),
      #(58, "piece_split", "ws-analysis", ""),
      #(24, "piece_assembled", "ws-qa", ""),
      #(18, "piece_put_in_blue_bin", "ws-qa", ""),
    ],
    branch_steps: [
      #("Web", 58, "piece_pulled", "ws-web", "ws-analysis"),
      #("Web", 36, "piece_put_in_blue_bin", "ws-web", ""),
      #("Mobile", 56, "piece_pulled", "ws-mobile", "ws-analysis"),
      #("Mobile", 30, "piece_put_in_blue_bin", "ws-mobile", ""),
    ],
  )

/// Analysis → Tech Conception → Web | Mobile → QA. Sofia leads Tech
/// Conception and the Branches, Inès leads Analysis and QA, and each works in
/// the Work Stations they lead.
const five_sql = "
insert into team_member (id, name) values
  ('pe-ines', 'Inès'), ('pe-sofia', 'Sofia'), ('pe-bob', 'Bob'),
  ('pe-alice', 'Alice'), ('pe-tom', 'Tom');

insert into work_station (id, name, position, branch, blue_bins, team_leader) values
  ('ws-analysis',   'Analysis',        1, null,     2, 'pe-ines'),
  ('ws-conception', 'Tech Conception', 2, null,     2, 'pe-sofia'),
  ('ws-web',        'Web',             3, 'Web',    2, 'pe-sofia'),
  ('ws-mobile',     'Mobile',          3, 'Mobile', 2, 'pe-sofia'),
  ('ws-qa',         'QA',              4, null,     2, 'pe-ines');

insert into station_team_member (station_id, team_member_id) values
  ('ws-analysis', 'pe-ines'), ('ws-conception', 'pe-sofia'),
  ('ws-web', 'pe-bob'), ('ws-web', 'pe-sofia'),
  ('ws-mobile', 'pe-alice'), ('ws-mobile', 'pe-sofia'),
  ('ws-qa', 'pe-tom'), ('ws-qa', 'pe-ines');

-- CHK-9 waits in Tech Conception's Blue Bin; no Branch has pulled its part yet.
update piece set state = 'in_bin', station_id = 'ws-conception',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-4 hour')
 where id = 'p-checkout-9';
" <> small_split_flow_sql <> "
insert into kanban (id, station_id) values
  ('kb-analysis-1', 'ws-analysis'),
  ('kb-conception-1', 'ws-conception'),
  ('kb-web-1', 'ws-web'),
  ('kb-mobile-1', 'ws-mobile'),
  ('kb-qa-1', 'ws-qa');

-- QA found a defect in OFF-4 that goes back to Tech Conception.
insert into rework (id, piece_id, station_id, description, opened_at)
values ('rw-1', 'p-offline-4', 'ws-conception',
        'The sync design says nothing of two devices editing the same note',
        strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'));
"

const five_history =
  History(
    steps: [
      #(78, "piece_pulled", "ws-analysis", ""),
      #(74, "piece_put_in_blue_bin", "ws-analysis", ""),
      #(70, "piece_pulled", "ws-conception", "ws-analysis"),
      #(64, "piece_put_in_blue_bin", "ws-conception", ""),
      #(58, "piece_split", "ws-conception", ""),
      #(24, "piece_assembled", "ws-qa", ""),
      #(18, "piece_put_in_blue_bin", "ws-qa", ""),
    ],
    branch_steps: [
      #("Web", 58, "piece_pulled", "ws-web", "ws-conception"),
      #("Web", 36, "piece_put_in_blue_bin", "ws-web", ""),
      #("Mobile", 56, "piece_pulled", "ws-mobile", "ws-conception"),
      #("Mobile", 30, "piece_put_in_blue_bin", "ws-mobile", ""),
    ],
  )

/// Analysis → Tech Conception → Web | iOS | Android → QA. Sofia leads Tech
/// Conception and the Branches, Inès leads Analysis and QA, and each works in
/// the Work Stations they lead.
const six_sql =
  "
insert into team_member (id, name) values
  ('pe-ines', 'Inès'), ('pe-sofia', 'Sofia'), ('pe-bob', 'Bob'),
  ('pe-alice', 'Alice'), ('pe-nina', 'Nina'), ('pe-tom', 'Tom');

insert into work_station (id, name, position, branch, blue_bins, team_leader) values
  ('ws-analysis',   'Analysis',        1, null,      2, 'pe-ines'),
  ('ws-conception', 'Tech Conception', 2, null,      2, 'pe-sofia'),
  ('ws-web',        'Web',             3, 'Web',     2, 'pe-sofia'),
  ('ws-ios',        'iOS',             3, 'iOS',     2, 'pe-sofia'),
  ('ws-android',    'Android',         3, 'Android', 2, 'pe-sofia'),
  ('ws-qa',         'QA',              4, null,      2, 'pe-ines');

insert into station_team_member (station_id, team_member_id) values
  ('ws-analysis', 'pe-ines'), ('ws-conception', 'pe-sofia'),
  ('ws-web', 'pe-bob'), ('ws-web', 'pe-sofia'),
  ('ws-ios', 'pe-alice'), ('ws-ios', 'pe-sofia'),
  ('ws-android', 'pe-nina'), ('ws-android', 'pe-sofia'),
  ('ws-qa', 'pe-tom'), ('ws-qa', 'pe-ines');

update piece set station_id = 'ws-analysis', assignee = 'pe-ines',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 hour')
 where id = 'p-billing-2';

update piece set state = 'in_bin', station_id = 'ws-conception',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-4 hour')
 where id = 'p-checkout-9';
update piece set state = 'backlog' where id = 'p-offline-5';

update piece set state = 'split', station_id = null,
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 day')
 where id = 'p-checkout-8';

insert into piece (id, demand_id, reference, number, state, station_id, assignee,
                   since, parent_id, branch) values
  ('p-checkout-8-web', 'd-checkout', '', 8, 'in_flow', 'ws-web', 'pe-bob',
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-6 hour'), 'p-checkout-8', 'Web'),
  ('p-checkout-8-ios', 'd-checkout', '', 8, 'in_bin', 'ws-ios', null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-2 hour'), 'p-checkout-8', 'iOS'),
  ('p-checkout-8-android', 'd-checkout', '', 8, 'in_flow', 'ws-android', 'pe-nina',
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-5 hour'), 'p-checkout-8', 'Android'),
  ('p-offline-4-web', 'd-offline', '', 4, 'assembled', null, null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'), 'p-offline-4', 'Web'),
  ('p-offline-4-ios', 'd-offline', '', 4, 'assembled', null, null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'), 'p-offline-4', 'iOS'),
  ('p-offline-4-android', 'd-offline', '', 4, 'assembled', null, null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'), 'p-offline-4', 'Android');

update piece set station_id = 'ws-qa', assignee = 'pe-tom',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour')
 where id = 'p-offline-4';

insert into kanban (id, station_id) values
  ('kb-analysis-1', 'ws-analysis'),
  ('kb-conception-1', 'ws-conception'),
  ('kb-web-1', 'ws-web'),
  ('kb-ios-1', 'ws-ios'),
  ('kb-android-1', 'ws-android'),
  ('kb-qa-1', 'ws-qa');

-- QA found a defect in OFF-4 that goes back to Tech Conception.
insert into rework (id, piece_id, station_id, description, opened_at)
values ('rw-1', 'p-offline-4', 'ws-conception',
        'The sync design says nothing of two devices editing the same note',
        strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'));
"

const six_history =
  History(
    steps: [
      #(78, "piece_pulled", "ws-analysis", ""),
      #(74, "piece_put_in_blue_bin", "ws-analysis", ""),
      #(70, "piece_pulled", "ws-conception", "ws-analysis"),
      #(66, "piece_put_in_blue_bin", "ws-conception", ""),
      #(64, "piece_split", "ws-conception", ""),
      #(24, "piece_assembled", "ws-qa", ""),
      #(18, "piece_put_in_blue_bin", "ws-qa", ""),
    ],
    branch_steps: [
      #("Web", 64, "piece_pulled", "ws-web", "ws-conception"),
      #("Web", 40, "piece_put_in_blue_bin", "ws-web", ""),
      #("iOS", 60, "piece_pulled", "ws-ios", "ws-conception"),
      #("iOS", 34, "piece_put_in_blue_bin", "ws-ios", ""),
      #("Android", 46, "piece_pulled", "ws-android", "ws-conception"),
      #("Android", 28, "piece_put_in_blue_bin", "ws-android", ""),
    ],
  )

/// The full Line of ten: QA per Branch, then UAT after the Assembly.
const full_sql =
  "
insert into team_member (id, name) values
  ('pe-ines', 'Inès'), ('pe-marc', 'Marc'), ('pe-sofia', 'Sofia'),
  ('pe-bob', 'Bob'), ('pe-lila', 'Lila'), ('pe-alice', 'Alice'),
  ('pe-karim', 'Karim'), ('pe-nina', 'Nina'), ('pe-tom', 'Tom'),
  ('pe-yasmine', 'Yasmine');

insert into work_station (id, name, position, branch, blue_bins, team_leader) values
  ('ws-analysis',    'Analysis',         1, null,      2, 'pe-ines'),
  ('ws-conception',  'Tech Conception',  2, null,      2, 'pe-sofia'),
  ('ws-web',         'Web',              3, 'Web',     2, 'pe-bob'),
  ('ws-ios',         'iOS',              3, 'iOS',     2, 'pe-alice'),
  ('ws-android',     'Android',          3, 'Android', 2, 'pe-nina'),
  ('ws-qa-web',      'QA Web',           4, 'Web',     2, 'pe-tom'),
  ('ws-qa-ios',      'QA iOS',           4, 'iOS',     2, 'pe-yasmine'),
  ('ws-qa-android',  'QA Android',       4, 'Android', 2, 'pe-tom'),
  ('ws-uat',         'UAT',              5, null,      1, 'pe-ines');

insert into station_team_member (station_id, team_member_id) values
  ('ws-analysis', 'pe-ines'), ('ws-analysis', 'pe-marc'),
  ('ws-conception', 'pe-sofia'), ('ws-conception', 'pe-marc'),
  ('ws-web', 'pe-bob'), ('ws-web', 'pe-lila'),
  ('ws-ios', 'pe-alice'), ('ws-ios', 'pe-karim'),
  ('ws-android', 'pe-nina'),
  ('ws-qa-web', 'pe-tom'),
  ('ws-qa-ios', 'pe-yasmine'),
  ('ws-qa-android', 'pe-tom'),
  ('ws-uat', 'pe-ines'), ('ws-uat', 'pe-sofia');

-- Analysis transforms a whole Piece: the trunk carries Pieces whole.
update piece set station_id = 'ws-analysis', assignee = 'pe-marc',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 hour')
 where id = 'p-billing-2';

-- CHK-9 waits in Tech Conception's Blue Bin; no Branch has pulled its part yet.
update piece set state = 'in_bin', station_id = 'ws-conception',
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-4 hour')
 where id = 'p-checkout-9';
update piece set state = 'backlog' where id = 'p-offline-5';

-- Past the Split a Piece flows as one Sub-Piece per Branch. The Piece itself
-- left the trunk once all three Branches pulled their part.
update piece set state = 'split', station_id = null,
                 since = strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 day')
 where id in ('p-checkout-8', 'p-offline-4');

insert into piece (id, demand_id, reference, number, state, station_id, assignee,
                   since, parent_id, branch) values
  ('p-checkout-8-web', 'd-checkout', '', 8, 'in_flow', 'ws-web', 'pe-bob',
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-6 hour'), 'p-checkout-8', 'Web'),
  ('p-checkout-8-ios', 'd-checkout', '', 8, 'in_bin', 'ws-ios', null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-2 hour'), 'p-checkout-8', 'iOS'),
  ('p-checkout-8-android', 'd-checkout', '', 8, 'in_flow', 'ws-android', 'pe-nina',
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-5 hour'), 'p-checkout-8', 'Android'),
  ('p-offline-4-web', 'd-offline', '', 4, 'in_bin', 'ws-qa-web', null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'), 'p-offline-4', 'Web'),
  ('p-offline-4-ios', 'd-offline', '', 4, 'in_flow', 'ws-qa-ios', 'pe-yasmine',
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'), 'p-offline-4', 'iOS'),
  ('p-offline-4-android', 'd-offline', '', 4, 'in_bin', 'ws-qa-android', null,
   strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-2 hour'), 'p-offline-4', 'Android');

insert into kanban (id, station_id) values
  ('kb-analysis-1', 'ws-analysis'),
  ('kb-conception-1', 'ws-conception'),
  ('kb-web-1', 'ws-web'),
  ('kb-ios-1', 'ws-ios'),
  ('kb-android-1', 'ws-android'),
  ('kb-qa-web-1', 'ws-qa-web'),
  ('kb-uat-1', 'ws-uat');

-- QA iOS found a defect in the iOS part of OFF-4; the Rework is against the
-- Work Station that made it.
insert into rework (id, piece_id, station_id, description, opened_at)
values ('rw-1', 'p-offline-4-ios', 'ws-ios',
        'Sync retries lose the last edit when the tunnel drops',
        strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-3 hour'));
"

/// The full Line, without the second hands of Analysis, Web and iOS: each
/// Work Station keeps its Team Leader.
const seven_trim_sql =
  "
update piece set assignee = 'pe-ines' where assignee = 'pe-marc';
delete from station_team_member
 where team_member_id in ('pe-marc', 'pe-lila', 'pe-karim');
delete from team_member where id in ('pe-marc', 'pe-lila', 'pe-karim');
"

/// The full Line, without the second hands of Web and iOS: Marc still helps
/// Analysis and Tech Conception.
const eight_trim_sql =
  "
delete from station_team_member where team_member_id in ('pe-lila', 'pe-karim');
delete from team_member where id in ('pe-lila', 'pe-karim');
"

/// The full Line, without the second hand of iOS.
const nine_trim_sql =
  "
delete from station_team_member where team_member_id = 'pe-karim';
delete from team_member where id = 'pe-karim';
"

const full_history =
  History(
    steps: [
      #(78, "piece_pulled", "ws-analysis", ""),
      #(74, "piece_put_in_blue_bin", "ws-analysis", ""),
      #(70, "piece_pulled", "ws-conception", "ws-analysis"),
      #(66, "piece_put_in_blue_bin", "ws-conception", ""),
      #(46, "piece_split", "ws-conception", ""),
      #(22, "piece_assembled", "ws-uat", ""),
      #(20, "piece_put_in_blue_bin", "ws-uat", ""),
    ],
    branch_steps: [
      #("Web", 64, "piece_pulled", "ws-web", "ws-conception"),
      #("Web", 52, "piece_put_in_blue_bin", "ws-web", ""),
      #("Web", 44, "piece_pulled", "ws-qa-web", "ws-web"),
      #("Web", 38, "piece_put_in_blue_bin", "ws-qa-web", ""),
      #("iOS", 60, "piece_pulled", "ws-ios", "ws-conception"),
      #("iOS", 45, "piece_put_in_blue_bin", "ws-ios", ""),
      #("iOS", 34, "piece_pulled", "ws-qa-ios", "ws-ios"),
      #("iOS", 28, "piece_put_in_blue_bin", "ws-qa-ios", ""),
      #("Android", 46, "piece_pulled", "ws-android", "ws-conception"),
      #("Android", 36, "piece_put_in_blue_bin", "ws-android", ""),
      #("Android", 31, "piece_pulled", "ws-qa-android", "ws-android"),
      #("Android", 25, "piece_put_in_blue_bin", "ws-qa-android", ""),
    ],
  )

/// The flow history of the Line: each Piece in the flow left the Backlog on
/// a pull of Analysis, and each deployed Piece crossed the whole Line. Hours
/// count back from its Deployment and stretch a little from one Piece to the
/// next, so the measures vary.
fn history_sql(history: History) -> String {
  let History(steps:, branch_steps:) = history
  let branches = list.map(branch_steps, fn(step) { step.0 }) |> list.unique
  let step_rows =
    list.map(steps, fn(step) {
      values([
        int.to_string(step.0),
        text(step.1),
        text(step.2),
        station(step.3),
      ])
    })
  let branch_step_rows =
    list.map(branch_steps, fn(step) {
      values([
        text(step.0),
        int.to_string(step.1),
        text(step.2),
        text(step.3),
        station(step.4),
      ])
    })
  "
insert into flow_event (at, kind, piece_id, payload)
select strftime('%Y-%m-%dT%H:%M:%SZ', since, '-1 day'),
       'piece_pulled', id, '{\"station\":\"ws-analysis\",\"from\":null}'
  from piece
 where parent_id is null and state not in ('backlog', 'deployed')
 order by 1;
" <> sub_pieces_sql(branches) <> "
with
  step(hours, kind, station, from_station) as (" <> rows_or_none(step_rows, 4) <> "),
  branch_step(branch, hours, kind, station, from_station) as (" <> rows_or_none(
    branch_step_rows,
    5,
  ) <> "),
  history(at_hours, kind, piece_id, station, from_station, deployed_at) as (
    select s.hours * (1 + (p.rowid % 3) * 0.3), s.kind, p.id, s.station,
           s.from_station, p.deployed_at
      from piece p, step s
     where p.state = 'deployed'
    union all
    select s.hours * (1 + (p.rowid % 3) * 0.3), s.kind, sub.id, s.station,
           s.from_station, p.deployed_at
      from piece p
      join piece sub on sub.parent_id = p.id
      join branch_step s on s.branch = sub.branch
     where p.state = 'deployed')
insert into flow_event (at, kind, piece_id, payload)
select strftime('%Y-%m-%dT%H:%M:%SZ', deployed_at, '-' || at_hours || ' hours'),
       kind, piece_id,
       case when kind = 'piece_pulled'
            then json_object('station', station, 'from', from_station)
            else json_object('station', station) end
  from history
 order by 1;

-- A Piece entered the Backlog when its Demand started, or at its first event
-- if that came earlier.
update piece
   set entered_at = min(
         (select d.started_on || 'T00:00:00Z' from demand d where d.id = piece.demand_id),
         coalesce((select min(e.at) from flow_event e where e.piece_id = piece.id),
                  '9999'))
 where parent_id is null;

insert into flow_event (at, kind, payload)
select created_at, 'kanban_sent', json_object('station', station_id)
  from kanban;
"
}

/// Each deployed Piece passed the Assembly with one Sub-Piece per Branch.
fn sub_pieces_sql(branches: List(String)) -> String {
  case branches {
    [] -> ""
    _ -> "
insert into piece (id, demand_id, reference, number, state, parent_id, branch)
select p.id || '-' || lower(b.branch), p.demand_id, '', p.number,
       'assembled', p.id, b.branch
  from piece p,
       (" <> list.map(branches, fn(branch) {
        "select " <> text(branch) <> " as branch"
      })
      |> string.join(" union all ") <> ") b
 where p.state = 'deployed';
"
  }
}

fn rows_or_none(rows: List(String), columns: Int) -> String {
  case rows {
    [] ->
      "select "
      <> list.repeat("null", columns) |> string.join(", ")
      <> " where 0"
    _ -> "values " <> string.join(rows, ",\n    ")
  }
}

fn values(fields: List(String)) -> String {
  "(" <> string.join(fields, ", ") <> ")"
}

fn text(value: String) -> String {
  "'" <> string.replace(value, "'", "''") <> "'"
}

/// `""` for a step that pulls from no Work Station.
fn station(id: String) -> String {
  case id {
    "" -> "null"
    _ -> text(id)
  }
}
