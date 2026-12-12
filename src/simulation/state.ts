import { nextTick, ref } from "vue"

/** A constant, so the real build drops the Simulation (`vite --mode simulation`). */
export const simulation = import.meta.env.MODE === "simulation"

/** Work takes time: a round, or a Piece Transformed or Repaired by hand, lands after this. */
export const workMs = 1600

export const appUrl = "https://line.bluebin.app"
export const simulationUrl = "https://try.line.bluebin.app/line"

/** The Team Member the visitor plays, or `""` for the owner of the Line. */
export const actingAs = ref("")

const joinKey = "bluebin.join"

/**
 * The code of a shared Simulation this tab joins as a Guest, from a `#join=<code>` link. Kept for
 * the tab, as the tabs of the app rewrite the URL and a reload must stay in the same Simulation.
 */
function readInvitation(): string | null {
  if (!simulation) return null
  const found = /^#join=([A-Za-z0-9_.-]+)$/.exec(location.hash)
  if (found) {
    sessionStorage.setItem(joinKey, found[1])
    history.replaceState(null, "", location.pathname + location.search)
  }
  return sessionStorage.getItem(joinKey)
}

export const invitation = readInvitation()

export const guest = invitation !== null

export function playAlone() {
  sessionStorage.removeItem(joinKey)
  location.assign("/line")
}

/** The API of the Simulation, compiled from Gleam: `start.ts` plugs it in. */
export type Engine = {
  call(method: string, path: string, body: string, teamMember: string): [number, string]
  /** `null` starts empty; a number loads the demo data for that many Team Members. */
  start(teamSize: number | null): void
  teamSizes: number[]
  fullTeam: number
}

let engine: Engine | null = null
const changes = new EventTarget()

type Remote = (method: string, path: string, body: string) => Promise<[number, string]>

let remote: Remote | null = null

export function plugRemote(found: Remote) {
  remote = found
}

export function onSimulatedChange(listener: () => void): () => void {
  changes.addEventListener("change", listener)
  return () => changes.removeEventListener("change", listener)
}

export function changed() {
  changes.dispatchEvent(new Event("change"))
}

export function answer(
  method: string,
  path: string,
  body: string,
  teamMember: string,
): [number, string] {
  if (!engine) throw new Error("The Simulation is not ready.")
  const [status, text] = engine.call(method, path, body, teamMember)
  if (method !== "GET" && status >= 200 && status < 300) {
    played = true
    changed()
  }
  return [status, text]
}

export async function simulatedFetch(path: string, init: RequestInit = {}): Promise<Response> {
  const method = (init.method ?? "GET").toUpperCase()
  const body = typeof init.body === "string" ? init.body : ""
  const [status, text] = remote
    ? await remote(method, path, body)
    : answer(method, path, body, actingAs.value)
  // A 204 may carry no body at all, not even an empty one.
  return new Response(text === "" ? null : text, {
    status,
    headers: { "content-type": "application/json" },
  })
}

/** The Team sizes the demo data comes in, from the Gleam side once the Simulation is loaded. */
export const demoTeamSizes = ref<number[]>([])

export function plugEngine(found: Engine) {
  engine = found
  demoTeamSizes.value = found.teamSizes
}

/** Whether the Line moved since it started: a reload would lose it, as it lives only in the page. */
let played = false

export const hasPlayed = () => played

/** Counts the restarts, so what tells of the last round can clear. */
export const restarts = ref(0)

export function restartSimulation(teamSize: number | null) {
  if (!engine) throw new Error("The Simulation is not ready.")
  engine.start(teamSize)
  played = false
  actingAs.value = ""
  restarts.value++
  changed()
}

/** Calls as the owner without telling the views: several calls end with one `flowed()`. */
export function quietCall(method: string, path: string, body?: unknown): [number, string] {
  if (!engine) throw new Error("The Simulation is not ready.")
  return engine.call(method, path, body === undefined ? "" : JSON.stringify(body), "")
}

const settlers = new Set<() => Promise<unknown>>()

/** A view that moves Pieces reloads with this, so the flow animates from its old state to its new. */
export function onFlowSettle(reload: () => Promise<unknown>): () => void {
  settlers.add(reload)
  return () => settlers.delete(reload)
}

/** A glide would snapshot the page under an open menu, a field being filled or a dialog. */
function inTheMiddleOfSomething() {
  return (
    document.activeElement?.matches("input, select, textarea, [contenteditable]") === true ||
    document.querySelector("dialog[open]") !== null
  )
}

/**
 * Tells the views of a change, and lets each Piece glide from where it was to where it is now
 * (a same-document View Transition), when a view that shows Pieces is open and motion is welcome.
 */
export async function flowed() {
  played = true
  const update = async () => {
    changed()
    await Promise.all([...settlers].map((reload) => reload()))
    await nextTick()
  }
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches
  if (settlers.size === 0 || still || inTheMiddleOfSomething() || !document.startViewTransition)
    return update()
  await document.startViewTransition(update).updateCallbackDone
}
