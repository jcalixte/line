<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from "vue"
import { lineFetch } from "../api"
import AppModal from "./AppModal.vue"
import {
  endSharing,
  guests,
  invite,
  inviteLink,
  pick,
  seats,
  takenFromHost,
  teamMembers as seated,
} from "../simulation/share"
import { seatOf } from "../simulation/seats"
import {
  botRound,
  findDefect,
  playRound,
  type Andons,
  type Defect,
  type Round,
  type Temperaments,
} from "../simulation/autoplay"
import {
  actingAs,
  flowed,
  guest,
  onSimulatedChange,
  quietCall,
  restarts,
} from "../simulation/state"
import type { TeamMember } from "../types"

defineEmits<{ restart: [] }>()

const teamMembers = ref<TeamMember[]>([])

async function load() {
  if (guest) return
  const response = await lineFetch("/api/team-members")
  if (!response.ok) return
  teamMembers.value = (await response.json()) as TeamMember[]
  if (actingAs.value !== "" && !teamMembers.value.some((one) => one.id === actingAs.value)) {
    actingAs.value = ""
  }
}

let stop = () => {}
onMounted(() => {
  void load()
  stop = onSimulatedChange(() => void load())
})
onBeforeUnmount(() => stop())

const myName = computed(
  () => seated.value.find((one) => one.id === actingAs.value)?.name || "Unnamed Team Member",
)

const takenName = computed(() => {
  if (takenFromHost.value === null) return null
  return seated.value.find((one) => one.id === takenFromHost.value)?.name || "Unnamed Team Member"
})

const roster = computed(() =>
  seated.value
    .filter((one) => one.id in seats.value)
    .map((one) => ({ id: one.id, name: one.name || "Unnamed Team Member" })),
)
const stillPicking = computed(
  () => guests.value.filter((peer) => seatOf(seats.value, peer) === null).length,
)

const inviting = ref(false)
const inviteError = ref<string | null>(null)
const copied = ref(false)
const copyFailed = ref(false)
const confirmingEnd = ref(false)

async function openInvite() {
  inviting.value = true
  confirmingEnd.value = false
  inviteError.value = null
  copied.value = false
  copyFailed.value = false
  try {
    await invite()
  } catch (cause) {
    inviteError.value = cause instanceof Error ? cause.message : String(cause)
  }
}

async function copyLink() {
  if (!inviteLink.value) return
  try {
    await navigator.clipboard.writeText(inviteLink.value)
    copied.value = true
    copyFailed.value = false
  } catch {
    copyFailed.value = true
  }
}

async function endForAll() {
  confirmingEnd.value = false
  inviting.value = false
  copied.value = false
  takenFromHost.value = null
  await endSharing()
}

const round = ref(0)
const told = ref<string | null>(null)
/** Dealt again at each restart: which Work Station is troublesome is for the players to find. */
let temperaments: Temperaments = new Map()
watch(restarts, () => {
  round.value = 0
  told.value = null
  waiting.value = null
  temperaments = new Map()
})

const said: [Exclude<keyof Round, "stuckAt">, string][] = [
  ["deployed", "deployed"],
  ["finished", "finished"],
  ["repaired", "repaired"],
  ["pulled", "pulled"],
  ["joined", "joined a Rework"],
  ["working", "still working"],
  ["stopped", "stopped by an Andon"],
]

function tell(done: Round) {
  const parts = said.filter(([key]) => done[key] > 0).map(([key, verb]) => `${done[key]} ${verb}`)
  return parts.length
    ? `Round ${round.value}: ${parts.join(", ")}`
    : `Round ${round.value}: nothing moved, no Kanban and no Piece in hand`
}

/** The Team Members a round plays: not the one the Host plays, nor any a Guest plays. */
const unplayed = (teamMember: string) =>
  teamMember !== actingAs.value && !(teamMember in seats.value)

/** Said aloud even while the bots run: an Andon a player leads waits for that player. */
const waiting = ref<string | null>(null)

function cord(andons: Andons) {
  const raised = andons.raised.map((one) =>
    one.waits
      ? `Andon on ${one.station}: ${one.teamLeader}, its Team Leader, closes it`
      : `Andon on ${one.station}`,
  )
  const closed = andons.closed.map((station) => `${station} runs again`)
  const mine = andons.raised.find((one) => one.waits)
  if (mine) waiting.value = `${mine.station} stops: ${mine.teamLeader} closes its Andon`
  return [...raised, ...closed].join(", ")
}

const found = (defect: Defect) =>
  `${defect.foundBy} found a defect in ${defect.piece}: Rework for ${defect.madeBy}`

async function raiseDefect() {
  try {
    const defect = findDefect(quietCall, Math.random, () => true, temperaments)
    told.value = defect
      ? found(defect)
      : "No Piece in hand to find a defect in: simulate a round first"
    if (defect) await flowed()
  } catch (cause) {
    told.value = cause instanceof Error ? cause.message : String(cause)
  }
}

/** Work takes time: a round the player asks for lands after this, filling the Simulate button. */
const roundMs = 1600
const paces = [2, 4, 8]
const pace = ref(4)
const bots = ref(false)

/** The round under way: it fills the Simulate button over `ms`, then lands on the Line. */
const working = ref<{ id: number; ms: number } | null>(null)
let tick: ReturnType<typeof setTimeout> | undefined
let started = 0

function after(ms: number, then: () => Promise<void>) {
  clearTimeout(tick)
  working.value = { id: ++started, ms }
  tick = setTimeout(() => {
    working.value = null
    void then()
  }, ms)
}

function halt() {
  clearTimeout(tick)
  working.value = null
}

async function land(byBots: boolean) {
  try {
    if (byBots) {
      const { round: done, defect, andons } = botRound(quietCall, unplayed, temperaments)
      round.value++
      const news = [cord(andons), defect ? found(defect) : ""].filter(Boolean).join("; ")
      told.value = news ? `Round ${round.value}: ${news}` : tell(done)
    } else {
      const done = playRound(quietCall, unplayed, temperaments)
      round.value++
      told.value = tell(done)
    }
    await flowed()
  } catch (cause) {
    told.value = cause instanceof Error ? cause.message : String(cause)
    bots.value = false
  }
}

/** A hidden page skips its turn: the Line waits for the player to come back. */
async function botTurn() {
  if (!document.hidden) await land(true)
  if (bots.value) after(pace.value * 1000, botTurn)
}

/** With the bots on, the next round comes now; else one round, once its work is done. */
function simulate() {
  if (bots.value) {
    halt()
    void botTurn()
  } else if (!working.value) {
    after(roundMs, () => land(false))
  }
}

watch(bots, (on) => (on ? after(pace.value * 1000, botTurn) : halt()))
onBeforeUnmount(halt)

const simulateLabel = computed(() =>
  bots.value ? "Next round" : working.value ? "Working…" : "Simulate a round",
)

/** The message alone: the round number has its own place in the readout. */
const news = computed(() => told.value?.replace(/^Round \d+: /, "") ?? null)

const changeError = ref<string | null>(null)

async function pickAgain() {
  changeError.value = null
  try {
    await pick("")
  } catch (cause) {
    changeError.value = cause instanceof Error ? cause.message : String(cause)
  }
}
</script>

<template>
  <div class="flex flex-wrap items-center gap-x-4 gap-y-3">
    <template v-if="guest">
      <p class="text-sm">
        You play <span class="font-semibold">{{ myName }}</span>
      </p>
      <button
        type="button"
        class="btn btn-sm btn-ghost"
        title="Pick another Team Member"
        @click="pickAgain"
      >
        Change
      </button>
      <span v-if="changeError" role="alert" class="text-sm text-error">{{ changeError }}</span>
    </template>
    <template v-else>
      <div class="flex flex-wrap items-center gap-2" role="group" aria-label="Simulate">
        <button
          type="button"
          class="btn btn-primary relative min-w-44 overflow-hidden"
          :aria-busy="working !== null && !bots"
          :title="
            bots
              ? 'Run the next round of the bots now'
              : 'Each Team Member that neither you nor a Guest plays works on their Next Thing for a moment, then the end of the Line deploys'
          "
          @click="simulate"
        >
          <span
            v-if="working"
            :key="working.id"
            class="round-progress"
            :style="{ animationDuration: `${working.ms}ms` }"
            aria-hidden="true"
          />
          <span class="relative">{{ simulateLabel }}</span>
        </button>
        <button
          type="button"
          class="btn btn-outline"
          title="A Work Station finds a defect in a Piece in its hands: a Rework for the Work Station that made it"
          @click="raiseDefect"
        >
          Find a defect
        </button>
        <div class="join">
          <button
            type="button"
            class="btn join-item gap-2"
            :class="bots ? 'btn-neutral' : 'btn-outline'"
            :aria-pressed="bots"
            title="Bots play every Team Member that neither you nor a Guest plays, a round every few seconds, and now and then find a defect. Some Work Stations are steadier than others: find which in Measures. Pick yours in Play as to play solo."
            @click="bots = !bots"
          >
            <span
              class="size-2.5 rounded-full"
              :class="bots ? 'bg-success motion-safe:animate-pulse' : 'border-2 border-current'"
              aria-hidden="true"
            />
            {{ bots ? "Pause the bots" : "Start the bots" }}
          </button>
          <label v-if="bots" class="sr-only" for="bot-pace">Bot pace</label>
          <select v-if="bots" id="bot-pace" v-model.number="pace" class="select join-item w-auto">
            <option v-for="seconds in paces" :key="seconds" :value="seconds">
              every {{ seconds }} s
            </option>
          </select>
        </div>
      </div>

      <!-- While the bots run, a round every few seconds would talk over the player. -->
      <p
        :aria-live="bots ? 'off' : 'polite'"
        class="order-last flex min-h-10 min-w-0 basis-full items-center gap-3 rounded-field bg-base-200 px-3 py-1.5 font-mono text-sm xl:order-none xl:basis-0 xl:grow"
      >
        <span class="shrink-0 font-semibold tabular-nums">
          <span class="opacity-70">Round</span> {{ String(round).padStart(2, "0") }}
        </span>
        <span class="h-4 w-px shrink-0 bg-base-content/25" aria-hidden="true" />
        <span v-if="news" class="min-w-0">{{ news }}</span>
        <span v-else class="min-w-0 opacity-70">Simulate a round, or start the bots</span>
      </p>
      <span role="status" class="sr-only">{{ waiting }}</span>

      <div class="ml-auto flex flex-wrap items-center gap-2 xl:ml-0">
        <label class="flex items-center gap-2 text-sm">
          <span class="whitespace-nowrap">Play as</span>
          <select v-model="actingAs" class="select w-auto min-w-44" @change="takenFromHost = null">
            <option value="">The owner of the Line</option>
            <option
              v-for="one in teamMembers"
              :key="one.id"
              :value="one.id"
              :disabled="one.id in seats"
            >
              {{ one.name || "Unnamed Team Member" }}{{ one.id in seats ? " (another Guest)" : "" }}
            </option>
          </select>
        </label>
        <button
          type="button"
          class="btn btn-ghost"
          title="Play this Line with other people"
          @click="openInvite"
        >
          Invite…<span v-if="guests.length" class="badge badge-sm badge-primary">{{
            guests.length
          }}</span>
        </button>
        <button
          type="button"
          class="btn btn-ghost"
          title="Load the demo data again, or start empty"
          @click="$emit('restart')"
        >
          Restart…
        </button>
      </div>
      <p v-if="takenName" role="status" class="basis-full text-sm">
        A Guest took {{ takenName }}: you play the owner.
      </p>
    </template>

    <AppModal v-if="inviting" @close="inviting = false">
      <h3 class="text-lg font-semibold">Invite Guests</h3>
      <p class="py-2 text-sm opacity-80">
        Send this link. Each Guest opens it and picks one Team Member. You stay the owner of the
        Line and play each Team Member that no Guest picks.
      </p>

      <p v-if="inviteError" role="alert" class="alert alert-error">{{ inviteError }}</p>
      <p v-else-if="!inviteLink" class="flex items-center gap-2 py-3 text-sm" role="status">
        <span class="loading loading-spinner loading-xs" aria-hidden="true" />
        Opening the room…
      </p>
      <template v-else>
        <div class="grid gap-2 pt-2">
          <label class="text-sm font-medium" for="simulation-link">Link to join</label>
          <div class="join w-full">
            <input
              id="simulation-link"
              :value="inviteLink"
              readonly
              class="input join-item w-full font-mono text-xs"
              @focus="($event.target as HTMLInputElement).select()"
            />
            <button type="button" class="btn btn-primary join-item" @click="copyLink">
              {{ copied ? "Copied" : "Copy" }}
            </button>
          </div>
          <p v-if="copyFailed" role="alert" class="text-sm">
            This browser did not copy the link. Select it and copy it yourself.
          </p>
        </div>

        <section class="mt-5" aria-labelledby="simulation-room">
          <h4 id="simulation-room" class="text-sm font-medium">In the room</h4>
          <ul class="mt-2 divide-y divide-base-300 rounded-box border border-base-300 text-sm">
            <li class="flex items-baseline justify-between gap-3 px-3 py-2">
              <span>You</span>
              <span class="text-right opacity-70"
                >The owner, and each Team Member no Guest plays</span
              >
            </li>
            <li
              v-for="one in roster"
              :key="one.id"
              class="flex items-baseline justify-between gap-3 px-3 py-2"
            >
              <span>A Guest</span>
              <span class="text-right">{{ one.name }}</span>
            </li>
            <li v-if="stillPicking" class="flex items-center gap-2 px-3 py-2" role="status">
              <span class="loading loading-dots loading-xs" aria-hidden="true" />
              {{
                stillPicking === 1
                  ? "1 Guest picks a Team Member"
                  : `${stillPicking} Guests pick a Team Member`
              }}
            </li>
          </ul>
          <p v-if="guests.length === 0" class="pt-2 text-sm opacity-80">
            No Guest yet. Each Guest shows here when they open the link.
          </p>
        </section>
      </template>

      <p class="pt-4 text-sm opacity-80">
        The Line lives in this page: when you close or reload it, the Simulation ends for every
        Guest. The browsers connect directly; some company networks block this.
      </p>

      <div v-if="confirmingEnd" class="mt-4 rounded-box bg-base-200 p-4" role="group">
        <p class="text-sm">
          Every Guest leaves the Simulation, and this link stops working. Your Line stays in this
          page.
        </p>
        <div class="mt-3 flex flex-wrap justify-end gap-2">
          <button type="button" class="btn btn-ghost" @click="confirmingEnd = false">
            Keep playing
          </button>
          <button type="button" class="btn btn-primary" @click="endForAll">
            End it for every Guest
          </button>
        </div>
      </div>
      <div v-else class="modal-action justify-between">
        <button v-if="inviteLink" type="button" class="btn btn-ghost" @click="confirmingEnd = true">
          End for every Guest…
        </button>
        <button type="button" class="btn ml-auto" @click="inviting = false">Close</button>
      </div>
    </AppModal>
  </div>
</template>
