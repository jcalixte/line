import bluebin/demand_code
import bluebin/demo
import gleam/dynamic/decode
import gleam/function
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import simplifile
import sqlight

/// Must stay under `data/`, the mounted volume, or the data is lost on
/// redeploy.
pub const workspaces_directory = "data/workspaces"

/// Raise it when `schema` changes, and add a step to `migrations` when the
/// change only adds; a database whose version has no step is refused
/// (ADR-0006).
const schema_version = 6

/// Parents before children. Foreign keys are not enforced at runtime: `ready`
/// runs this inside a transaction, where SQLite ignores the pragma, and
/// request connections leave it off.
const schema =
  "
pragma foreign_keys = on;

create table demand (
  id           text primary key,
  label        text not null,
  client       text not null,
  started_on   text not null,
  due_on       text not null,
  pieces_asked integer not null,
  state        text not null default 'active',
  code         text
);

create table team_member (
  id         text primary key,
  name       text not null,
  removed_at text
);

create table work_station (
  id          text primary key,
  name        text not null,
  position    integer not null,
  branch      text,
  blue_bins   integer not null,
  parent_branch text,
  team_leader text references team_member(id)
);

create table station_team_member (
  station_id     text not null references work_station(id),
  team_member_id text not null references team_member(id),
  primary key (station_id, team_member_id)
);

create table piece (
  id          text primary key,
  demand_id   text not null references demand(id),
  reference   text not null,
  state       text not null,
  deployed_at text,
  released_at text,
  station_id  text references work_station(id),
  assignee    text references team_member(id),
  since       text,
  parent_id   text references piece(id),
  branch      text,
  urgent      integer,
  entered_at  text,
  number      integer,
  skips       text
);

create table flow_event (
  id       integer primary key autoincrement,
  at       text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
  kind     text not null,
  piece_id text references piece(id),
  payload  text
);

create table kanban (
  id         text primary key,
  station_id text not null references work_station(id),
  created_at text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
);

create table rework (
  id           text primary key,
  piece_id     text not null references piece(id),
  station_id   text not null references work_station(id),
  description  text not null,
  opened_at    text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
  closed_at    text,
  raised_by    text references work_station(id),
  assignee     text references team_member(id),
  started_at   text,
  paused_piece text references piece(id)
);

create table deviation (
  id         integer primary key autoincrement,
  at         text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
  rule       text not null,
  station_id text not null references work_station(id),
  piece_id   text references piece(id),
  reason     text not null
);

create table piece_pass (
  piece_id       text not null references piece(id),
  station_id     text not null references work_station(id),
  team_member_id text references team_member(id),
  at             text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
  primary key (piece_id, station_id)
);

create table andon (
  id         integer primary key autoincrement,
  station_id text not null references work_station(id),
  raised_by  text references team_member(id),
  raised_at  text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
  closed_by  text references team_member(id),
  closed_at  text
);
-- One open Andon per Work Station.
create unique index andon_open on andon(station_id) where closed_at is null;

create table working_calendar (
  id        integer primary key check (id = 1),
  days      text not null,
  day_start text not null,
  day_end   text not null
);
insert into working_calendar (id, days, day_start, day_end)
values (1, '12345', '09:00', '16:00');

create table holiday (
  day   text primary key,
  label text not null
);

create table line_step (
  position   integer primary key,
  name       text not null,
  renamed_at text
);

-- The Line's name and the names it gives its Demands and Pieces (F41).
create table line_label (
  id      integer primary key check (id = 1),
  name    text not null default 'Line',
  demand  text not null,
  demands text not null,
  piece   text not null,
  pieces  text not null
);
insert into line_label (id, demand, demands, piece, pieces)
values (1, 'Feature', 'Features', 'User Story', 'User Stories');

-- A Team Member who joins a Piece by Help the Rework, without its Assignment.
-- One helped Piece at a time; the row goes when the help ends.
create table helper (
  team_member_id text primary key references team_member(id),
  piece_id       text not null references piece(id),
  rework_id      text not null references rework(id),
  since          text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
);
"

/// Keyed by the version a step upgrades from. A step only adds, and keeps its
/// own SQL: `schema` moves on.
const migrations = [
  #(
    2,
    "
create table helper (
  team_member_id text primary key references team_member(id),
  piece_id       text not null references piece(id),
  rework_id      text not null references rework(id),
  since          text not null default (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
);
",
  ),
  // `migrate` runs `backfill_codes` after this step.
  #(
    3,
    "
alter table demand add column code text;
alter table piece add column number integer;
update piece
   set number = (select count(*) from piece o
                  where o.demand_id = piece.demand_id and o.parent_id is null
                    and o.rowid <= piece.rowid)
 where parent_id is null;
update piece
   set number = (select p.number from piece p where p.id = piece.parent_id)
 where parent_id is not null;
",
  ),
  #(4, "alter table work_station add column parent_branch text;\n"),
  #(5, "alter table piece add column skips text;\n"),
]

const seed_passes_sql =
  "
insert or ignore into piece_pass (piece_id, station_id, team_member_id, at)
select p.id, w.id,
       (select sp.team_member_id from station_team_member sp
         where sp.station_id = w.id order by sp.rowid limit 1),
       p.deployed_at
  from piece p, work_station w
 where p.state = 'deployed' and p.deployed_at is not null;

insert or ignore into piece_pass (piece_id, station_id, team_member_id, at)
select p.id, w.id,
       (select sp.team_member_id from station_team_member sp
         where sp.station_id = w.id order by sp.rowid limit 1),
       p.since
  from piece p
  join work_station here on here.id = p.station_id
  join work_station w on w.branch is p.branch and w.position < here.position
 where p.station_id is not null;

update rework
   set raised_by = coalesce(raised_by,
         (select p.station_id from piece p where p.id = rework.piece_id)),
       assignee = coalesce(assignee,
         (select pp.team_member_id from piece_pass pp
           where pp.station_id = rework.station_id
             and pp.piece_id = rework.piece_id)),
       started_at = coalesce(started_at, opened_at)
 where closed_at is null;
"

const seed_steps_sql =
  "
insert into line_step (position, name)
select w.position,
       case when w.position = (select min(position) from work_station)
            then 'From the Backlog'
            else 'Step ' || w.position end
from work_station w
group by w.position;
"

const seed_demands_sql =
  "
insert into demand (id, label, client, started_on, due_on, pieces_asked, state, code) values
  ('d-checkout', 'Checkout redesign', 'Retail',    date('now', '-10 day'), date('now', '+11 day'), 12, 'active', 'CHK'),
  ('d-offline',  'Offline mode',      'Field Ops', date('now', '-15 day'), date('now', '+5 day'),  10, 'active', 'OFF'),
  ('d-billing',  'Billing export',    'Finance',   date('now', '-3 day'),  date('now', '+25 day'),  8, 'active', 'BIL');

with recursive n(i) as (select 1 union all select i + 1 from n where i < 12)
insert into piece (id, demand_id, reference, number, state, deployed_at)
select 'p-checkout-' || i, 'd-checkout', '', i,
  case when i <= 7 then 'deployed' when i <= 9 then 'in_flow' else 'backlog' end,
  case when i <= 7 then strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-' || (8 - i) || ' day') end
from n;

with recursive n(i) as (select 1 union all select i + 1 from n where i < 10)
insert into piece (id, demand_id, reference, number, state, deployed_at)
select 'p-offline-' || i, 'd-offline', '', i,
  case when i <= 3 then 'deployed' when i <= 5 then 'in_flow' else 'backlog' end,
  case when i <= 3 then strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-' || (12 - 3 * i) || ' day') end
from n;

with recursive n(i) as (select 1 union all select i + 1 from n where i < 8)
insert into piece (id, demand_id, reference, number, state, deployed_at)
select 'p-billing-' || i, 'd-billing', '', i,
  case when i = 1 then 'deployed' when i = 2 then 'in_flow' else 'backlog' end,
  case when i = 1 then strftime('%Y-%m-%dT%H:%M:%SZ', 'now', '-1 day') end
from n;

update piece set released_at = deployed_at where state = 'deployed';

insert into flow_event (at, kind, piece_id, payload)
select at, kind, id, null
from (select deployed_at as at, 'piece_deployed' as kind, id, 0 as step
        from piece where state = 'deployed'
      union all
      select released_at, 'piece_released', id, 1
        from piece where state = 'deployed')
order by at, step;
"

/// `workspace` must be a checked identity (see `bluebin/workspace`): it
/// becomes part of a file path.
pub fn workspace_path(workspace: String) -> String {
  workspaces_directory <> "/" <> workspace <> ".db"
}

pub type Start {
  Demo
  Empty
}

/// Migrates under the write lock: the SPA's concurrent first-load requests
/// wait, then see the current version.
pub fn ready(database: String, start: Start) -> Result(Nil, sqlight.Error) {
  open(database, start, function.identity, fn(_) { Ok(Nil) })
}

pub fn open(
  database: String,
  start: Start,
  on_store_error store_error: fn(sqlight.Error) -> e,
  run run: fn(sqlight.Connection) -> Result(a, e),
) -> Result(a, e) {
  // The data can be wiped while the server runs: SQLite makes the file, not
  // its directory.
  let _ = simplifile.create_directory_all(directory_of(database))
  use connection <- with_connection_at(database)
  use version <- result.try(
    user_version(connection) |> result.map_error(store_error),
  )
  use _ <- result.try(
    case version == schema_version {
      True -> Ok(Nil)
      False ->
        transaction(connection, function.identity, fn() {
          prepare(connection, start)
        })
    }
    |> result.map_error(store_error),
  )
  run(connection)
}

/// Container healthcheck. Uses `sqlight.open`, not `with_connection_at`, which
/// crashes when the file cannot open.
pub fn check(database: String) -> Result(Nil, sqlight.Error) {
  use connection <- result.try(sqlight.open(database))
  let version = user_version(connection)
  let _ = sqlight.close(connection)
  result.replace(version, Nil)
}

pub fn directory_of(path: String) -> String {
  case string.split(path, "/") |> list.reverse {
    [_, _, ..] as parts ->
      parts |> list.drop(1) |> list.reverse |> string.join("/")
    _ -> "."
  }
}

pub fn with_connection_at(
  database: String,
  run: fn(sqlight.Connection) -> a,
) -> a {
  use connection <- sqlight.with_connection(database)
  // During a rolling deploy the old and the new container write to the same
  // file for a few seconds: wait for the lock instead of failing with BUSY.
  let _ = sqlight.exec("pragma busy_timeout = 5000;", connection)
  // Outside any transaction, where SQLite ignores it. Switching a new file
  // fails with BUSY when another connection does it at the same moment, and
  // skips the busy wait: one of them succeeds, the next connections see WAL.
  let _ = sqlight.exec("pragma journal_mode = wal;", connection)
  run(connection)
}

pub fn prepare(
  connection: sqlight.Connection,
  start: Start,
) -> Result(Nil, sqlight.Error) {
  use version <- result.try(user_version(connection))
  case version {
    0 -> {
      use _ <- result.try(sqlight.exec(
        schema
          <> "\npragma user_version = "
          <> int.to_string(schema_version)
          <> ";",
        connection,
      ))
      case start {
        Demo -> seed(connection, demo.full_team)
        Empty -> sqlight.exec(start_empty_sql, connection)
      }
    }
    _ -> migrate(connection, version)
  }
}

/// Runs in the caller's transaction.
fn migrate(
  connection: sqlight.Connection,
  version: Int,
) -> Result(Nil, sqlight.Error) {
  case version == schema_version, list.key_find(migrations, version) {
    True, _ -> Ok(Nil)
    False, Ok(step) -> {
      use _ <- result.try(sqlight.exec(
        step <> "\npragma user_version = " <> int.to_string(version + 1) <> ";",
        connection,
      ))
      use _ <- result.try(case version {
        3 -> backfill_codes(connection)
        _ -> Ok(Nil)
      })
      migrate(connection, version + 1)
    }
    False, Error(Nil) ->
      Error(sqlight.SqlightError(
        code: sqlight.GenericError,
        message: "schema version "
          <> int.to_string(version)
          <> ", expected "
          <> int.to_string(schema_version),
        offset: -1,
      ))
  }
}

fn backfill_codes(
  connection: sqlight.Connection,
) -> Result(Nil, sqlight.Error) {
  use demands <- result.try(
    sqlight.query(
      "select id, label, state = 'active' from demand
      order by state = 'active' desc, rowid",
      on: connection,
      with: [],
      expecting: {
        use id <- decode.field(0, decode.string)
        use label <- decode.field(1, decode.string)
        use active <- decode.field(2, sqlight.decode_bool())
        decode.success(#(id, label, active))
      },
    ),
  )
  use _ <- result.try(
    list.try_fold(demands, [], fn(taken, demand) {
      let #(id, label, active) = demand
      let code = demand_code.propose(label, taken)
      use _ <- result.map(sqlight.query(
        "update demand set code = ?2 where id = ?1",
        on: connection,
        with: [sqlight.text(id), sqlight.text(code)],
        expecting: decode.success(Nil),
      ))
      case active {
        True -> [code, ..taken]
        False -> taken
      }
    }),
  )
  sqlight.exec(demand_code.write_references_sql <> ";", connection)
}

fn user_version(connection: sqlight.Connection) -> Result(Int, sqlight.Error) {
  let decoder = {
    use version <- decode.field(0, decode.int)
    decode.success(version)
  }
  use rows <- result.try(sqlight.query(
    "pragma user_version",
    on: connection,
    with: [],
    expecting: decoder,
  ))
  case rows {
    [version, ..] -> Ok(version)
    [] -> Ok(0)
  }
}

fn seed(
  connection: sqlight.Connection,
  team_size: Int,
) -> Result(Nil, sqlight.Error) {
  use line_sql <- result.try(
    demo.line_sql(team_size)
    |> result.replace_error(sqlight.SqlightError(
      code: sqlight.GenericError,
      message: "no demo Line for a Team of " <> int.to_string(team_size),
      offset: -1,
    )),
  )
  use _ <- result.try(seed_when_empty(connection, "demand", seed_demands_sql))
  use _ <- result.try(seed_when_empty(
    connection,
    "work_station",
    line_sql <> seed_passes_sql,
  ))
  use _ <- result.try(seed_when_empty(connection, "line_step", seed_steps_sql))
  sqlight.exec(demand_code.write_references_sql <> ";", connection)
}

/// Loads the demo data again, on a Line sized for `team_size` Team Members:
/// one of `demo.team_sizes`.
pub fn reset(
  connection: sqlight.Connection,
  team_size: Int,
) -> Result(Nil, sqlight.Error) {
  use <- transaction(connection, function.identity)
  use _ <- result.try(sqlight.exec(
    empty_sql <> default_calendar_and_labels_sql,
    connection,
  ))
  seed(connection, team_size)
}

pub fn reset_empty(
  connection: sqlight.Connection,
) -> Result(Nil, sqlight.Error) {
  use <- transaction(connection, function.identity)
  sqlight.exec(empty_sql <> start_empty_sql, connection)
}

/// `begin immediate` takes the write lock at once, so a busy database waits
/// at the start instead of failing at the first write.
pub fn transaction(
  connection: sqlight.Connection,
  on_store_error store_error: fn(sqlight.Error) -> e,
  run run: fn() -> Result(a, e),
) -> Result(a, e) {
  use _ <- result.try(
    sqlight.exec("begin immediate;", connection)
    |> result.map_error(store_error),
  )
  case run() {
    Ok(value) ->
      case sqlight.exec("commit;", connection) {
        Ok(Nil) -> Ok(value)
        Error(error) -> {
          let _ = sqlight.exec("rollback;", connection)
          Error(store_error(error))
        }
      }
    Error(failure) -> {
      let _ = sqlight.exec("rollback;", connection)
      Error(failure)
    }
  }
}

pub fn now(connection: sqlight.Connection) -> Result(Int, sqlight.Error) {
  sqlight.query(
    "select cast(strftime('%s', 'now') as integer)",
    on: connection,
    with: [],
    expecting: decode.at([0], decode.int),
  )
  |> result.map(fn(rows) { list.first(rows) |> result.unwrap(0) })
}

/// Children before parents, so it also runs where `foreign_keys` is on.
const empty_sql =
  "
delete from helper;
delete from andon;
delete from deviation;
delete from rework;
delete from kanban;
delete from piece_pass;
delete from flow_event;
delete from station_team_member;
delete from piece;
delete from demand;
delete from work_station;
delete from team_member;
delete from line_step;
delete from sqlite_sequence;
"

const default_calendar_and_labels_sql =
  "
delete from holiday;
update working_calendar set days = '12345', day_start = '09:00', day_end = '16:00';
update line_label
   set demand = 'Feature', demands = 'Features',
       piece = 'User Story', pieces = 'User Stories';
"

/// The one Blue Bin is empty, so the Work Station holds its one Kanban.
const start_empty_sql =
  "
insert into team_member (id, name)
values ('pe-' || lower(hex(randomblob(6))), 'Team Member 1');

insert into work_station (id, name, position, branch, blue_bins, team_leader)
select 'ws-' || lower(hex(randomblob(6))), 'Work Station 1', 1, null, 1, id
  from team_member;

insert into station_team_member (station_id, team_member_id)
select w.id, p.id from work_station w, team_member p;

insert into kanban (id, station_id)
select 'kb-' || lower(hex(randomblob(6))), id from work_station;

insert into flow_event (at, kind, payload)
select created_at, 'kanban_sent', json_object('station', station_id) from kanban;

insert into line_step (position, name) values (1, 'From the Backlog');
"

fn seed_when_empty(
  connection: sqlight.Connection,
  table: String,
  sql: String,
) -> Result(Nil, sqlight.Error) {
  let count_decoder = {
    use count <- decode.field(0, decode.int)
    decode.success(count)
  }
  use rows <- result.try(sqlight.query(
    "select count(*) from " <> table,
    on: connection,
    with: [],
    expecting: count_decoder,
  ))
  case rows {
    [0] -> sqlight.exec(sql, connection)
    _ -> Ok(Nil)
  }
}
