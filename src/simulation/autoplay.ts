import type { Line, NextThing, TeamMember, TeamMemberView, WorkStation } from "../wire.ts"
import { isUpstream } from "../shape.ts"

/** The API of the Simulation, called as the owner of the Line. */
export type Call = (method: string, path: string, body?: unknown) => [number, string]

export type Round = {
  deployed: number
  pulled: number
  finished: number
  repaired: number
  joined: number
  /** Team Members who kept at their Piece or Rework: their Work Station did not finish it this round. */
  working: number
}

export type Defect = { piece: string; foundBy: string; madeBy: string; description: string }

const defects = [
  "The total ignores the discount",
  "The page breaks on an empty list",
  "The date shows in the wrong time zone",
  "The error message is missing",
  "The button does nothing on mobile",
  "The export drops the last row",
  "A long name overflows its column",
  "The search misses accented letters",
]

/**
 * How a Work Station behaves under the bots. `finishes`: the chance to finish a Piece or a repair in
 * one round, so its Touch Time varies. `defects`: how often it makes a defect, against 1 for an
 * ordinary Work Station.
 */
export type Temperament = {
  kind: "steady" | "ordinary" | "troublesome"
  finishes: number
  defects: number
}

const kinds: Temperament[] = [
  { kind: "troublesome", finishes: 0.4, defects: 3 },
  { kind: "steady", finishes: 0.95, defects: 0.2 },
  { kind: "ordinary", finishes: 0.75, defects: 1 },
]

/** By Work Station id; a Work Station added in Design gets one when the bots first meet it. */
export type Temperaments = Map<string, Temperament>

/** Every Work Station behaves the same: it finishes in one round and makes ordinary defects. */
const even: Temperament = { kind: "ordinary", finishes: 1, defects: 1 }

/**
 * Gives a temperament to each Work Station that has none, dealt in turn from a shuffled deck, so a
 * Line of two or more always has a troublesome one and a steady one.
 */
export function temper(
  temperaments: Temperaments,
  stations: { id: string }[],
  random: () => number = Math.random,
) {
  const fresh = shuffled(
    stations.filter((one) => !temperaments.has(one.id)),
    random,
  )
  const dealt = temperaments.size
  fresh.forEach((one, index) => temperaments.set(one.id, kinds[(dealt + index) % kinds.length]))
}

function temperamentOf(temperaments: Temperaments | undefined, station: string): Temperament {
  return temperaments?.get(station) ?? even
}

function read<T>(call: Call, path: string): T {
  const [status, text] = call("GET", path)
  if (status !== 200) throw new Error(`The Simulation answered ${status} to ${path}`)
  return JSON.parse(text) as T
}

/** A 409 asks for a Deviation: a played Team Member follows the pull rules, so it skips. */
function post(call: Call, path: string, body: unknown): boolean {
  const [status] = call("POST", path, body)
  return status >= 200 && status < 300
}

function act(
  call: Call,
  teamMember: string,
  next: NextThing,
  finishes: (station: string) => boolean,
): keyof Round | null {
  switch (next.kind) {
    case "continue":
      if (!finishes(next.assignment.station)) return "working"
      return next.assignment.kind === "rework"
        ? post(call, "/api/rework/repair", { rework: next.assignment.id })
          ? "repaired"
          : null
        : post(call, "/api/finish", { station: next.assignment.station, piece: next.assignment.id })
          ? "finished"
          : null
    case "take_rework":
      return post(call, "/api/assign", { kind: "rework", id: next.rework, teamMember })
        ? "joined"
        : null
    case "take_kanban":
      return post(call, "/api/pull", { station: next.station, teamMember }) ? "pulled" : null
    case "help_the_rework":
      return post(call, "/api/help", { rework: next.rework, teamMember }) ? "joined" : null
    default:
      return null
  }
}

/**
 * One round of work: the Pieces waiting at the end of the Line are deployed, then each Team Member
 * no Guest plays does their Next Thing once, the nearest to Deployment first, so a Kanban sent
 * downstream can be pulled upstream in the same round.
 */
export function playRound(
  call: Call,
  played: (teamMember: string) => boolean,
  temperaments?: Temperaments,
  random: () => number = Math.random,
): Round {
  const round: Round = { deployed: 0, pulled: 0, finished: 0, repaired: 0, joined: 0, working: 0 }
  const line = read<Line>(call, "/api/line")
  if (temperaments) temper(temperaments, line.stations, random)
  const finishes = (station: string) => random() < temperamentOf(temperaments, station).finishes
  for (const station of line.stations) {
    const waiting = [
      ...station.blueBins.filter((bin) => bin.deploysHere && bin.id).map((bin) => bin.id),
      ...station.overflow.filter((extra) => extra.deploysHere).map((extra) => extra.id),
    ]
    for (const piece of waiting) {
      if (post(call, "/api/deploy", { piece, hold: false })) round.deployed++
    }
  }

  const position = new Map(line.stations.map((station) => [station.id, station.position]))
  const nearest = (one: TeamMember) =>
    Math.max(-1, ...one.stations.map((id) => position.get(id) ?? -1))
  const teamMembers = read<TeamMember[]>(call, "/api/team-members")
    .filter((one) => played(one.id))
    .sort((a, b) => nearest(b) - nearest(a))

  for (const one of teamMembers) {
    const view = read<TeamMemberView>(call, `/api/team-members/${encodeURIComponent(one.id)}/next`)
    const done = act(call, one.id, view.next, finishes)
    if (done) round[done]++
  }
  return round
}

export function moved(round: Round): number {
  return round.deployed + round.pulled + round.finished + round.repaired + round.joined
}

/** Draws without replacement, each item as likely as its weight: a weighted shuffle. */
function weighted<T>(items: T[], weight: (item: T) => number, random: () => number): T[] {
  return items
    .map((item) => ({ item, key: random() ** (1 / Math.max(weight(item), 0.01)) }))
    .sort((a, b) => b.key - a.key)
    .map(({ item }) => item)
}

function shuffled<T>(items: T[], random: () => number): T[] {
  const copy = [...items]
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(random() * (i + 1))
    ;[copy[i], copy[j]] = [copy[j], copy[i]]
  }
  return copy
}

/**
 * A Work Station finds a defect in a Piece in its hands, made upstream. A Piece already under
 * Rework or paused is skipped, and so is one held by a Team Member `finds` leaves out. The Work
 * Station that made it is drawn by how often it makes defects, among those on the Route of the
 * Piece; `odds` of it decide once whether the defect is there at all.
 */
export function findDefect(
  call: Call,
  random: () => number = Math.random,
  finds: (teamMember: string | null) => boolean = () => true,
  temperaments?: Temperaments,
  odds: (madeBy: string) => number = () => 1,
): Defect | null {
  const stations = read<Line>(call, "/api/line").stations
  if (temperaments) temper(temperaments, stations, random)
  const nodes = stations.map((one) => ({
    id: one.id,
    position: one.position,
    branch: one.branch,
    parentBranch: one.parentBranch ?? null,
  }))
  const candidates = stations.flatMap((station) =>
    station.inProgress
      .filter((item) => !item.underRework && !item.paused && finds(item.teamMemberId))
      .map((item) => ({ station, item })),
  )
  const description = defects[Math.floor(random() * defects.length)]
  let rolled = false
  for (const { station, item } of shuffled(candidates, random)) {
    const upstream = stations.filter((one: WorkStation) => isUpstream(nodes, one.id, station.id))
    for (const madeBy of weighted(
      upstream,
      (one) => temperamentOf(temperaments, one.id).defects,
      random,
    )) {
      if (!rolled) {
        if (random() >= odds(madeBy.id)) return null
        rolled = true
      }
      const raised = post(call, "/api/rework", {
        station: station.id,
        piece: item.id,
        madeBy: madeBy.id,
        description,
      })
      if (raised) {
        return { piece: item.piece, foundBy: station.name, madeBy: madeBy.name, description }
      }
    }
  }
  return null
}

/**
 * Each bot round, a Piece held by a bot carries a defect with this chance, times how often the
 * Work Station that made it makes defects: about 1 in 30 for a steady one, 1 in 2 for a
 * troublesome one.
 */
const defectChance = 1 / 6

/**
 * A round of the bots: they do the Next Thing of each Team Member `plays` lets them have, each
 * Work Station as fast as its temperament, and now and then one of them finds a defect, more often
 * one made by a troublesome Work Station.
 */
export function botRound(
  call: Call,
  plays: (teamMember: string) => boolean,
  temperaments: Temperaments,
  random: () => number = Math.random,
): { round: Round; defect: Defect | null } {
  const round = playRound(call, plays, temperaments, random)
  const held = (teamMember: string | null) => teamMember !== null && plays(teamMember)
  const odds = (madeBy: string) =>
    Math.min(1, defectChance * temperamentOf(temperaments, madeBy).defects)
  const defect = findDefect(call, random, held, temperaments, odds)
  return { round, defect }
}
