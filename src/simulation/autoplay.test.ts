import assert from "node:assert/strict"
import { before, test } from "node:test"
import type { Line } from "../wire.ts"
import { findDefect, moved, playRound, type Call } from "./autoplay.ts"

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
