import assert from "node:assert/strict"
import { before, test } from "node:test"
import type { Line } from "../wire.ts"
import {
  botRound,
  findDefect,
  moved,
  playRound,
  temper,
  type Call,
  type Temperaments,
} from "./autoplay.ts"

let gleam: typeof import("../../sim/build/dev/javascript/simulation/simulation.mjs")

before(async () => {
  await import(new URL("../../sim/test/sql_js.mjs", import.meta.url).href)
  gleam = await import("../../sim/build/dev/javascript/simulation/simulation.mjs")
})

const call: Call = (method, path, body) => {
  const [status, text] = gleam.call(
    method,
    path,
    body === undefined ? "" : JSON.stringify(body),
    "",
  )
  return [status, text]
}

function line(): Line {
  return JSON.parse(call("GET", "/api/line")[1]) as Line
}

const inHand = () => line().stations.reduce((total, one) => total + one.inProgress.length, 0)

test("rounds of work pull, finish and deploy Pieces on the demo Line", () => {
  gleam.start(gleam.full_team())
  const totals = { deployed: 0, pulled: 0, finished: 0 }
  for (let i = 0; i < 12; i++) {
    const round = playRound(call, () => true)
    totals.deployed += round.deployed
    totals.pulled += round.pulled
    totals.finished += round.finished
  }
  assert.ok(totals.pulled > 0, `pulled ${totals.pulled}`)
  assert.ok(totals.finished > 0, `finished ${totals.finished}`)
  assert.ok(totals.deployed > 0, `deployed ${totals.deployed}`)
})

test("a Team Member a Guest plays is left to the Guest", () => {
  gleam.start(gleam.full_team())
  const round = playRound(call, () => false)
  assert.equal(moved(round) - round.deployed, 0)
})

test("a found defect opens a Rework on an upstream Work Station, then it is repaired", () => {
  gleam.start(gleam.full_team())
  for (let i = 0; i < 4 && inHand() === 0; i++) playRound(call, () => true)
  const defect = findDefect(call, () => 0.5)
  assert.ok(defect, "no Piece in hand could get a defect")
  const madeBy = line().stations.find((one) => one.name === defect.madeBy)
  assert.ok(madeBy?.rework.some((one) => one.piece === defect.piece))
  let repaired = 0
  for (let i = 0; i < 6; i++) repaired += playRound(call, () => true).repaired
  assert.ok(repaired > 0)
})

test("an empty Line has no defect to find", () => {
  gleam.start_empty()
  assert.equal(findDefect(call), null)
})

test("the bots leave alone the Team Member the player plays, and find defects only in their own hands", () => {
  gleam.start(gleam.full_team())
  const teamMembers = JSON.parse(call("GET", "/api/team-members")[1]) as { id: string }[]
  const player = teamMembers[0].id
  const plays = (teamMember: string) => teamMember !== player
  const work = () => call("GET", `/api/team-members/${player}/next`)[1]
  const before = JSON.parse(work()).assignments
  let defects = 0
  for (let i = 0; i < 10; i++) {
    const { defect } = botRound(call, plays, new Map(), () => 0)
    if (!defect) continue
    defects++
    const holder = line()
      .stations.flatMap((one) => one.inProgress)
      .find((one) => one.piece === defect.piece)
    assert.notEqual(holder?.teamMemberId, player)
  }
  assert.ok(defects > 0)
  assert.deepEqual(JSON.parse(work()).assignments, before)
})

/** A seeded generator, so a run over many rounds tells the same story every time. */
function seeded(seed: number) {
  return () => {
    seed = (seed * 1664525 + 1013904223) % 2 ** 32
    return seed / 2 ** 32
  }
}

test("a Line of two or more Work Stations has a troublesome one and a steady one", () => {
  for (let size = 2; size <= 7; size++) {
    const temperaments: Temperaments = new Map()
    temper(
      temperaments,
      Array.from({ length: size }, (_, i) => ({ id: `ws-${i}` })),
      seeded(size),
    )
    const kinds = new Set([...temperaments.values()].map((one) => one.kind))
    assert.ok(kinds.has("troublesome") && kinds.has("steady"), `${size}: ${[...kinds]}`)
  }
})

test("a troublesome Work Station makes more defects than a steady one, and works slower", () => {
  const random = seeded(42)
  const made = new Map<string, number>()
  let working = 0
  const temperaments: Temperaments = new Map()
  for (let game = 0; game < 4; game++) {
    gleam.start(gleam.full_team())
    temperaments.clear()
    for (let i = 0; i < 40; i++) {
      const { round, defect } = botRound(call, () => true, temperaments, random)
      working += round.working
      if (!defect) continue
      const madeBy = line().stations.find((one) => one.name === defect.madeBy)
      const kind = temperaments.get(madeBy?.id ?? "")?.kind ?? "ordinary"
      made.set(kind, (made.get(kind) ?? 0) + 1)
    }
  }
  const count = (kind: string) =>
    [...temperaments.values()].filter((one) => one.kind === kind).length || 1
  const rate = (kind: string) => (made.get(kind) ?? 0) / count(kind)
  assert.ok(rate("troublesome") > rate("steady") * 3, JSON.stringify([...made]))
  assert.ok(working > 0)
})

test("a stuck bot raises an Andon; a bot Team Leader closes it, a player's waits for them", () => {
  gleam.start(gleam.full_team())
  const stuck: Temperaments = new Map(
    line().stations.map((one) => [
      one.id,
      { kind: "troublesome", finishes: 0, defects: 0, andons: 1 } as const,
    ]),
  )
  const random = seeded(7)
  let raised = 0
  let closed = 0
  for (let i = 0; i < 12; i++) {
    const { andons } = botRound(call, () => true, stuck, random)
    raised += andons.raised.length
    closed += andons.closed.length
    assert.ok(andons.raised.every((one) => !one.waits))
  }
  assert.ok(raised > 0 && closed > 0, `raised ${raised}, closed ${closed}`)

  gleam.start(gleam.full_team())
  const leaders = new Set(line().stations.map((one) => one.teamLeader))
  const ids = JSON.parse(call("GET", "/api/team-members")[1]) as { id: string; name: string }[]
  const leaderIds = new Set(ids.filter((one) => leaders.has(one.name)).map((one) => one.id))
  const plays = (teamMember: string) => !leaderIds.has(teamMember)
  let waits = 0
  for (let i = 0; i < 12; i++) {
    const { andons } = botRound(call, plays, stuck, random)
    assert.equal(andons.closed.length, 0)
    waits += andons.raised.filter((one) => one.waits).length
  }
  assert.ok(waits > 0)
})
