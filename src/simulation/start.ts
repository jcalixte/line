import { Result$Error$0 } from "../../sim/build/dev/javascript/simulation/gleam.mjs"
import * as gleam from "../../sim/build/dev/javascript/simulation/simulation.mjs"
import wasmUrl from "sql.js/dist/sql-wasm-browser.wasm?url"
import { loadSqlite } from "./sqlite"
import { guests } from "./share"
import { hasPlayed, plugEngine } from "./state"

/** Loaded only in the Simulation build: SQLite and the Gleam API stay out of the real app. */
export async function startSimulation() {
  await loadSqlite(wasmUrl)
  const engine = {
    call: gleam.call,
    start(teamSize: number | null) {
      const started = teamSize === null ? gleam.start_empty() : gleam.start(teamSize)
      if (!started.isOk())
        throw new Error(`The Simulation did not start: ${Result$Error$0(started)}`)
    },
    teamSizes: gleam.team_sizes().toArray(),
    fullTeam: gleam.full_team(),
  }
  engine.start(engine.fullTeam)
  plugEngine(engine)
}

/**
 * The Line lives only in this page: before a reload or a close loses what was played, or ends the
 * Simulation for its Guests, the browser asks the Host to confirm (it shows its own wording).
 */
addEventListener("beforeunload", (event) => {
  if (hasPlayed() || guests.value.length > 0) event.preventDefault()
})
