# Line

A pull system for software teams, built on Toyota Production System principles: Takt Time, one-piece flow, Heijunka and Just-In-Time. Teams design their Line and then run their daily work in it. Work moves only when a downstream Work Station signals that it can take more.

## Language

### Flow

**Line**:
The ordered chain of Work Stations that a Piece crosses from Demand to Deployment.
_Avoid_: value stream, value flow, kanban system, pipeline, workflow, board

**Work Station**:
A team of Team Members that does one step of the Line.
_Avoid_: column, stage, step, lane

**Demand**:
A request for a quantity of Pieces by a due date, for example a Feature.
_Avoid_: request, ticket, epic

**Demand Code**:
A short code of two to four capital letters that names one active Demand in its Line, for example CHK for "Checkout redesign".
_Avoid_: prefix, key, initials, project key

**Client**:
The person or group that asks for a Demand and receives its Pieces at their Release.
_Avoid_: customer, stakeholder, user, requester

**Backlog**:
The queue where Pieces wait, in Heijunka Sequence, for a Kanban from the first Work Station.
_Avoid_: inbox, todo, icebox

**Piece**:
The matter that a Work Station transforms, and that follows the Kanbans through the Line, for example a User Story.
_Avoid_: card, ticket, task, item

**Sub-Piece**:
A part of a Piece, or of a Sub-Piece, created by a Split, that must rejoin the other parts before the Piece is complete, for example the iOS part of a User Story.
_Avoid_: subtask, child ticket

**Piece Reference**:
The short name of a Piece: its Demand Code and its number in its Demand, for example CHK-3, and for a Sub-Piece its last Branch too, for example CHK-3 · iOS.
_Avoid_: id, ticket number, key, US-3

**Route**:
The Work Stations of the Line that one Piece goes through, in Line order. By default a Piece goes through every Work Station.
_Avoid_: path, workflow, itinerary, skip list

**Split**:
The point where a Piece divides into Sub-Pieces that flow in parallel, one per Branch.
_Avoid_: fork

**Branch**:
A chain of one or more Work Stations between a Split and its Assembly, that transforms one Sub-Piece. It can hold a nested Split.
_Avoid_: lane, track, path

**Assembly**:
The explicit action by which the Work Station after the Branches pulls all Sub-Pieces of one Piece together, to make the Piece complete again.
_Avoid_: restructure, merge, join, sub-assembly

**Kanban**:
A signal that authorizes one Work Station to make one more Piece, sent when a downstream Work Station pulls a Piece out of a Blue Bin.
_Avoid_: card, ticket, task

**Blue Bin**:
A container that holds one finished Piece until the downstream Work Station pulls it.
_Avoid_: done column, outbox, buffer

**Rework**:
The repair of a defect in a Piece, found downstream of the Work Station that made it.
_Avoid_: bug fix, fix, back to dev, reopen

**Deviation**:
An action that breaks a pull rule or the Heijunka Sequence after a warning, recorded with its reason.
_Avoid_: override, exception, violation, bypass

**Help Downstream**:
The act of a Team Member without a Kanban helping the downstream Work Station that holds up the flow, instead of starting new work.
_Avoid_: swarm, help out, firefighting

**Help the Rework**:
The act of a Team Member of the Work Station that found a defect, or of the Work Station that made it, joining its open Rework, for example to reproduce the defect, write the failing test, or check the repair.
_Avoid_: swarm, pairing, QA support

**Helper**:
A Team Member who joins a Piece in another Team Member's hands, by Help the Rework or Help Downstream, without taking its Assignment.
_Avoid_: pair, co-assignee, reviewer, contributor

**Deployment**:
The moment a complete Piece leaves the last Work Station of its Route and runs in production, even if the Client cannot use it yet.
_Avoid_: ship, push to prod, delivery, go live

**Release**:
The moment the Client can use a deployed Piece, for example when its feature flag goes on.
_Avoid_: go live, launch, rollout, delivery

### Pace

**Takt Time**:
The available Working Time divided by the number of Pieces asked for in that time, for one Demand or for the whole Line.
_Avoid_: velocity, cycle time

**Takt Gap**:
The number of Pieces that a Demand is ahead of (+) or behind (−) its Takt Time at a given moment.
_Avoid_: delay, slippage, burn-down, variance

**Bottleneck**:
The Work Station that limits the pace of the Line: the slowest of the Work Stations whose Touch Time per Piece is over the Takt Time of the Line, or one whose Blue Bins in front are full. Other Work Stations over the Takt Time show as Over Takt Time.
_Avoid_: constraint, slow station

**Forecast**:
The day the last Piece of a Demand will reach Deployment at its current pace: the Pieces it has left, at the rate of Pieces it has deployed per working day since it started.
_Avoid_: ETA, estimate, projection

**On-Time Delivery**:
The share of Demands delivered by their due date. A Demand is delivered at the Release of its last Piece.
_Avoid_: success rate, SLA

**Andon**:
A signal, visible to all Team Members of a Line, that the flow has a problem, for example a Demand behind its Takt Time.
_Avoid_: alert, alarm, notification

**Heijunka**:
The levelling of volume and Product Mix of the Pieces that leave the Backlog.
_Avoid_: load balancing, smoothing

**Heijunka Sequence**:
The computed order of the Pieces in the Backlog that levels the Product Mix, from the Takt Time of each active Demand.
_Avoid_: priority, ranking, backlog order

**Product Mix**:
The proportion of Pieces from different Demands in the flow.
_Avoid_: ratio, allocation

### Measures

**Working Calendar**:
The working days, working hours and holidays of a Line.
_Avoid_: schedule, business hours, opening hours

**Calendar Time**:
Elapsed time on the clock, nights, weekends and holidays included.
_Avoid_: wall time, real time

**Working Time**:
Elapsed time counted only inside the Working Calendar.
_Avoid_: business time, office time

**Lead Time**:
The time from entering the Backlog to Release, measured for each Piece and for each Demand (until its last Piece).
_Avoid_: cycle time, delivery time

**Line Lead Time**:
The time from the first Work Station pulling a Piece out of the Backlog to its Deployment: the part of the Lead Time that the Line itself makes.
_Avoid_: production lead time, flow time, cycle time, build time

**Touch Time**:
The time Team Members actually spend transforming a Piece at a Work Station, between pulling it in and putting it in a Blue Bin, without pauses.
_Avoid_: processing time, work time, cycle time

**Rework Time**:
The Touch Time spent on Rework, counted against the Work Station that made the defect.
_Avoid_: bug time, fix time

**First Pass Yield**:
The share of Pieces that leave a Work Station and need no Rework later.
_Avoid_: quality rate, success rate, defect rate

**Stagnation Time**:
The time a Piece waits with nobody transforming it: in the Backlog, in a Blue Bin, paused, or deployed and waiting for its Release.
_Avoid_: idle time, wait time, blocked time

**Station Lead Time**:
The time from a Work Station pulling a Piece in to the downstream Work Station pulling it out of the Blue Bin.
_Avoid_: stage time, column time

**Replenishment Time**:
The time from a Work Station pulling a Piece in to putting it in its Blue Bin, pauses included.
_Avoid_: processing time, cycle time, refill time

**Starvation Time**:
The time a Work Station holds a Kanban but has no Piece to pull.
_Avoid_: idle time, blocked time, starving

**Andon Time**:
The time an Andon stops a Work Station, from its raise until its Team Leader closes it.
_Avoid_: downtime, stop time, outage

### Team Members and Accounts

**Team Member**:
Someone's place in one Line, in one or more of its Work Stations.
_Avoid_: person, worker, user, resource, operator

**Team Leader**:
A Team Member of a Work Station who answers its Andons.
_Avoid_: manager, lead, supervisor, dispatcher

**Priority List**:
The ordered list of Rework and Kanbans that one Work Station must do next.
_Avoid_: my kanban, personal kanban, board, inbox, to-do, work queue

**Assignment**:
The link between one item of a Work Station's Priority List and the one Team Member of that Work Station who does it.
_Avoid_: allocation, dispatch, affectation, ownership

**Account**:
Someone who signs in to Bluebin, known by a first name, a last name and an email.
_Avoid_: user, login, identity, profile

**Workspace**:
All the Lines of one Account, its owner. Each Line has a name and its own data.
_Avoid_: tenant, organization, board

**Simulation**:
One Line, off the real Lines, where a team practises its work (Training Within Industry): it lives only in the visitor's page, with no sign-in and nothing saved, and the visitor plays the owner or any Team Member and changes who at any time.
_Avoid_: demo, sandbox, playground, Public Workspace

**Host**:
The visitor whose page runs a Simulation that Guests join from its link; the Host plays the owner of the Line and each Team Member that no Guest picks.
_Avoid_: server, admin, organizer

**Guest**:
A visitor who joins the Simulation of a Host from its link and plays one Team Member that no other Guest plays.
_Avoid_: player, participant, member

**Shared Line**:
A Line that anyone can look at from its link, signed in or not.
_Avoid_: public Line, open Line

**Private Line**:
A Line that only the owner of its Workspace and its own Team Members can see.
_Avoid_: hidden Line, secret Line

## Relationships

- A **Line** is an ordered chain of **Work Stations**; a **Split** opens parallel **Branches** and an **Assembly** closes them
- A **Work Station** has one or more **Team Members**; a **Team Member** belongs to one or more **Work Stations**
- A **Work Station** has a configured number of **Blue Bins**; each **Blue Bin** holds zero or one **Piece**; a second **Piece** is a **Deviation**
- A **Work Station** never has more **Kanbans** than empty **Blue Bins**
- A **Kanban** targets exactly one **Work Station**
- A **Demand** is decomposed into one or more **Pieces**; a **Piece** belongs to exactly one **Demand**
- A **Demand** has exactly one **Demand Code**; no two active **Demands** of a **Line** have the same **Demand Code**, so a delivered **Demand** frees its code
- The Line tool proposes the initials of the **Demand** label as its **Demand Code**; a **Team Member** can change it at any time, and every **Piece Reference** of that **Demand** changes with it
- The **Pieces** of a **Demand** are numbered 1, 2, 3… in the order they enter the **Backlog**; the number never changes, even when the **Heijunka Sequence** or a **Deviation** changes the order
- A **Sub-Piece** has the **Piece Reference** of its **Piece** and the name of its **Branch**
- A **Demand** comes from exactly one **Client**; a **Client** can have many **Demands**
- A **Demand** has one **Takt Time**: its available Working Time divided by its number of **Pieces**
- A **Demand** has no **Forecast** until one of its **Pieces** is deployed; it is late when its **Forecast** falls after its due date
- The **Takt Time** of the **Line** combines all active **Demands**: 1 ÷ (sum of 1 ÷ **Takt Time** of each active **Demand**); it changes when a **Demand** enters or ends
- A **Demand** ends at the **Release** of its last **Piece**; until then it counts in the **Takt Time** of the **Line**, even when all its **Pieces** are deployed
- A **Work Station** compares its **Touch Time** per **Piece** with the **Takt Time** of the **Line**, not of one **Demand**
- Several **Work Stations** can be over the **Takt Time**; only the slowest of them is the **Bottleneck**
- A **Piece** has no size; the team decides how big each **Piece** is. **Takt Time** counts **Pieces**, so a **Piece** much bigger than the others shows as a slow **Touch Time** against the **Takt Time** and a falling **Takt Gap**
- A **Piece** waits in the **Backlog**, then flows alone through the **Line** (one-piece flow)
- A **Piece** leaves the **Line** at its **Deployment**; its **Release** comes at the same time or later, and is not the work of a **Work Station**
- By default a **Piece** is released at its **Deployment**; a **Team Member** can hold it for a later **Release** instead. A **Piece** held for **Release** has already left the **Line**: it takes no **Blue Bin**, its **Kanban** is already sent, and holding it is not a **Deviation**
- Several deployed **Pieces** can have one **Release** together, for example the web, iOS and Android **Pieces** of one **Demand**
- Line measures count **Deployments**: **Takt Gap**, **Andon** and **Forecast** show if the **Line** keeps its pace. Client measures count **Releases**: **Lead Time** and **On-Time Delivery** show what the **Client** gets
- The wait from **Deployment** to **Release** is **Stagnation Time** of the **Piece**, so a common **Release** date shows its cost in the **Lead Time**
- The **Heijunka Sequence** decides which **Piece** leaves the **Backlog**; a **Kanban** from the first **Work Station** of its **Route** decides when
- In the **Heijunka Sequence**, each **Demand** spreads the **Pieces** it has left in the **Backlog** evenly over the Working Time it has left until its due date; each **Piece** has an ideal slot at the middle of its interval, counted from now; the earliest slot goes first, then the earliest due date, then first-in, first-out
- A late **Demand** gets more slots in the **Heijunka Sequence**, mixed with the other **Demands**; its **Takt Gap** still uses its **Takt Time**
- Inside one **Demand**, **Pieces** keep first-in, first-out order
- A **Team Member** can reorder the **Heijunka Sequence** by hand for urgent work, only as a **Deviation**
- A manual reorder moves the next **Piece** of one **Demand** to the top of the **Backlog**, behind the **Pieces** already moved there; **Pieces** further back in the same **Demand** keep their order
- A **Split** opens one **Branch** per **Sub-Piece**; each **Branch** ends at the same **Assembly**
- A **Branch** can hold several **Work Stations**, for example iOS then QA iOS
- Each **Branch** has its own number of **Work Stations**: the **Branches** of one **Split** do not need the same length
- A **Branch** can open a nested **Split**; an **Assembly** at a later **Work Station** of the same **Branch** closes it. A nested **Branch** does not open another **Split**
- Each **Branch** name is unique in the **Line**, so a **Sub-Piece** shows only its last **Branch**: CHK-3 · iOS, not CHK-3 · Mobile · iOS
- A **Piece** is complete only when all its **Sub-Pieces** pass the **Assembly**
- A **Piece** has exactly one **Route**; a **Demand** gives the same **Route** to all its **Pieces** when they enter the **Backlog**, and a **Team Member** can change the **Route** of one **Piece** only while it waits in the **Backlog**
- A **Piece** goes straight past a **Work Station** that is not on its **Route**: the next **Work Station** of its **Route** pulls it from the **Blue Bin** before, or from the **Backlog**, and the **Kanban** goes back to the **Work Station** whose **Blue Bin** it left
- A **Route** keeps each **Work Station** that does an **Assembly** for the **Piece**, and the **Work Station** before each **Split** it goes through; a **Split** opens only the **Branches** on the **Route**, and the **Assembly** waits only for their **Sub-Pieces**. A **Sub-Piece** has the **Route** of its **Piece**
- A **Piece** is deployed from the last **Work Station** of its **Route**
- A **Work Station** pulls first the **Piece** that waits the longest in a **Blue Bin** before it on its **Route**, then the next **Piece** of the **Heijunka Sequence** whose **Route** starts there
- **Rework** names only a **Work Station** on the **Route** of the **Piece**
- An **Assembly** is possible only when every **Sub-Piece** of the **Piece** is in the last **Blue Bin** of its **Branch**, and needs a **Kanban** of the **Work Station** after the **Branches**
- One **Assembly** sends one **Kanban** to the last **Work Station** of each **Branch**
- At a **Split**, each **Branch** pulls its own **Sub-Piece** with its own **Kanban**; the **Piece** leaves the upstream **Blue Bin** only when all its **Sub-Pieces** are pulled
- Across a **Split**, the **Lead Time** of a **Piece** is set by its slowest **Sub-Piece**
- Every **Work Station** transforms one **Piece** at a time; no **Work Station** waits for all **Pieces** of a **Demand**
- Each **Piece** is deployed as soon as it is complete, at the pace of its **Demand**'s **Takt Time**
- **Lead Time** = **Touch Time** + **Stagnation Time**
- **Lead Time** = the **Backlog** wait + the sum of the **Station Lead Times** + the wait from **Deployment** to **Release**
- **Lead Time** = the **Backlog** wait + **Line Lead Time** + the wait from **Deployment** to **Release**; the **Line** makes only its **Line Lead Time**: **Heijunka** and the **Demands** set the **Backlog** wait, and the **Client** sets the wait for **Release**
- Across a **Split**, the **Line Lead Time** of a **Piece** is set by its slowest **Sub-Piece**, as its **Lead Time** is
- A **Piece** counts in a period by its **Deployment** for **Line Lead Time** and the output of the **Line**, and by its **Release** for **Lead Time** and on-time delivery: the **Line**'s work shows in the week it is done, the **Client**'s view in the week it can use it
- **Station Lead Time** = **Replenishment Time** + the wait in its **Blue Bin**; **Replenishment Time** = **Touch Time** at that **Work Station** + its pauses
- **Lead Time**, **Line Lead Time**, **Station Lead Time**, **Stagnation Time**, **Starvation Time** and **Andon Time** are shown in **Working Time** by default, and in **Calendar Time** as a second view
- **Touch Time** is net time, so it is the same in both views
- **Takt Time** always uses **Working Time**
- The **Takt Gap** of a **Demand** = its deployed **Pieces** − the elapsed **Working Time** ÷ its **Takt Time**
- A **Demand** with a **Takt Gap** of −1 or less raises an **Andon**
- In a period, the **Takt Time** of each active **Demand** asks for its **Working Time** in the period ÷ its **Takt Time** in **Pieces**; the **Line** is on takt when its deployed **Pieces** reach the sum, and behind takt below it
- More deployed **Pieces** than the **Takt Time** asks for is spare capacity, not a better result: making faster than the **Takt Time** is overproduction, so the **Line** can do with fewer **Kanbans** or take more **Demands**
- A **Rework** that waits one hour of **Working Time** with no active **Assignment** raises an **Andon** on the **Work Station** that made the defect
- Any **Team Member** can raise an **Andon** on their **Work Station**; it stops that **Work Station** until its **Team Leader** closes it
- While an **Andon** stops a **Work Station**, its **Team Members** pull a new **Piece** only as a **Deviation**; pull spreads the stop upstream and downstream by itself
- A **Work Station** has exactly one **Team Leader**; a **Team Member** can be **Team Leader** of several **Work Stations**
- A **Team Leader** answers **Andons** and never pushes **Assignments**
- A **Team Member** links to zero or one **Account**; an **Account** is at most one **Team Member** in each **Line**, and can be one in zero, one or more **Lines**
- The owner links a **Team Member** to an **Account** by its email; the link holds from that **Account**'s next sign-in
- A linked **Team Member** shows the first and last name of its **Account**; the owner names only the **Team Members** with no **Account**
- A **Workspace** has exactly one owner **Account**; its owner and each **Account** that is a **Team Member** in one of its **Lines** can open it
- A **Simulation** belongs to no **Workspace** and no **Account**; it starts from the demo data, follows the same rules as any **Line**, and ends when its page closes
- A **Simulation** is practice off the **Line**: a **Team Member** learns the rules of the **Line** there by doing them, before and beside the real work, and nothing done there counts in a real **Line**
- A **Simulation** has one **Host** and any number of **Guests**; each **Guest** plays exactly one **Team Member**, and the **Simulation** ends for every **Guest** when its **Host** ends it or closes its page; the **Line** stays with the **Host**
- Only the owner of a **Workspace** makes, renames, empties or redesigns its **Lines** (**Work Stations**, **Team Members**, **Blue Bins**, labels), and makes each one **Shared** or **Private**
- A **Team Member** with an **Account** does the daily flow of their **Line** (pull, **Andon**, **Rework**, **Deviation**, **Assignment**, **Release**) and adds **Demands**
- A linked **Team Member** acts only through their own **Account**; the owner acts for the **Team Members** with no **Account**
- Apart from the owner's changes, an **Account** acts in a **Line** only as one of its **Team Members**; in a **Shared Line** where it is not a **Team Member**, it only looks
- A **Line** is either a **Shared Line** or a **Private Line**; the owner of its **Workspace** chooses which when making it, and can change it at any time
- A **Workspace** has one or more **Lines**, each with its own name; no **Demand**, **Piece**, **Team Member** or **Work Station** belongs to two **Lines**
- A **Line** has exactly one **Working Calendar**
- A **Line** can change while it runs: only an empty **Blue Bin** or a **Work Station** with no **Piece**, open **Rework** or open **Andon** can go, and each change is dated in the flow log
- A new **Blue Bin** brings one **Kanban** to its **Work Station**; a removed empty **Blue Bin** takes one back
- **Starvation Time** belongs to a **Work Station**, never to a **Piece**, and is not part of the **Lead Time**
- The **Andon Time** of a **Line** is the time at least one of its **Work Stations** is stopped; stops at the same time count once
- A **Team Member** transforms at most one **Piece** at a time; when another **Piece** comes into their hands, the one nearest to **Deployment** stays active and the other pauses, and the paused time is **Stagnation Time**. On a tie, the new **Piece** waits: finishing beats starting
- A **Work Station** transforms as many **Pieces** at the same time as it has **Team Members** working
- Priority works in two stages: first which **Work Station** must work, then which **Team Member** of that **Work Station** does it (**Assignment**)
- Stage 1: across the **Line**, the **Work Station** nearest to **Deployment** comes first
- A **Work Station** has one **Priority List**, made of its **Rework** and its **Kanbans**, ordered: **Rework** first, then the oldest **Kanban**
- Stage 2: an **Assignment** gives one item of a **Priority List** to one **Team Member** of that **Work Station**
- A **Team Member** sees the **Assignments** they hold in all their **Work Stations**; the **Assignment** in the **Work Station** nearest to **Deployment** comes first
- For a **Kanban**, a free **Team Member** takes the top item of the **Priority List** of their **Work Station** nearest to **Deployment**; nobody pushes a **Kanban** to a **Team Member**
- A **Piece** pulled at a **Work Station** of one **Team Member** goes by default to that **Team Member**
- For **Rework**, the **Assignment** goes by default to the **Team Member** who transformed the **Piece** at that **Work Station**
- Any **Team Member** of a **Work Station** can reassign an **Assignment** to another **Team Member** of the same **Work Station**
- A **Team Member** has at most one active **Assignment**; the others are paused
- A **Piece** has one **Assignment** and zero or more **Helpers**; a **Helper** adds people, not time, so **Touch Time** and **Rework Time** stay the time of the **Piece**
- A **Team Member** is the **Helper** of at most one **Piece** at a time; becoming a **Helper** pauses their active **Assignment**, and the paused time is **Stagnation Time**
- A **Team Member** becomes a **Helper** only of a **Piece** whose **Assignment** someone holds; a **Rework** with no **Assignment** waits for one, and after one hour raises an **Andon**
- A **Helper** stops when they choose, and at the latest when the cause ends: **Help the Rework** ends when the **Rework** closes, **Help Downstream** when the **Piece** goes into a **Blue Bin**; then their paused **Assignment** nearest to **Deployment** becomes active again
- **Rework** pauses the **Piece** that the **Team Member** is transforming upstream
- A **Piece** never moves backward: the **Work Station** that finds a defect raises **Rework** and names the **Work Station** that made it; a **Team Member** of that **Work Station** comes to repair the **Piece** where it is
- When the **Work Station** that found a defect finishes the **Piece**, it accepts the repair: the **Rework** closes, as if repaired
- When only one upstream **Work Station** can have made the defect, **Rework** names it by default
- While **Rework** waits or runs, the downstream **Work Station** does not pull a new **Piece**; it does **Help the Rework**, **Help Downstream**, or waits
- **Rework** is **Touch Time** of the **Piece**, and also **Rework Time** of the **Work Station** that made the defect
- Each **Rework** lowers the **First Pass Yield** of the **Work Station** that made the defect
- Inside one **Work Station**, the **Piece** to pull is the first one in the upstream **Blue Bin**, which keeps the **Heijunka Sequence**
- A **Deviation** always has a reason given by the **Team Member**, and is visible to everyone at once
- **Help Downstream** never goes to a **Work Station** stopped by its open **Rework**: only the **Team Members** of the two **Work Stations** concerned **Help the Rework**
- A **Team Member** with no **Kanban** does **Help Downstream** when possible, and waits otherwise; a **Team Member** starts work without a **Kanban** only as a **Deviation**

## Example dialogue

> **Dev:** "Both **Blue Bins** of Development are full and I just finished my **Piece**. What do I do?"
> **Domain expert:** "You have no **Kanban**, so you don't start a new **Piece**. **Help Downstream** on QA if you can, otherwise wait. When QA pulls a **Piece** out of a **Blue Bin**, Development gets a **Kanban**."

> **Dev:** "Tech Conception is done. Does the **Piece** go to Frontend?"
> **Domain expert:** "It reaches a **Split**: the web, iOS and Android **Branches** each pull a **Sub-Piece**, and each **Branch** has its own QA. UAT starts only with the **Assembly**, when all three **Sub-Pieces** are ready."

> **Dev:** "My **Piece** sat in the Development **Blue Bin** all night, and QA had nothing to do all morning. Is that the same waste?"
> **Domain expert:** "No. The night is the **Stagnation Time** of the **Piece**. The morning is the **Starvation Time** of QA. Only the first one is inside the **Lead Time**."

> **Dev:** "QA iOS found a defect in OFF-3. Do I move it back to iOS?"
> **Domain expert:** "No, a **Piece** never moves backward. QA iOS raises **Rework** against iOS. The **Rework** goes to the top of the iOS **Priority List**, Alice gets the **Assignment**, pauses her current **Piece**, and repairs OFF-3 where it is. The repair counts as **Rework Time** for iOS."

> **Dev:** "QA iOS has a free **Blue Bin** and a **Kanban**, but Alice still repairs OFF-4. Can Yasmine pull CHK-8?"
> **Domain expert:** "Only as a **Deviation**. The free **Blue Bin** does not change it: QA iOS found the defect, so it stops until the **Rework** closes. Yasmine can **Help the Rework**: she joins OFF-4 as a **Helper**, reproduces the defect and checks the repair with Alice. Alice keeps the **Assignment**. When the **Rework** closes, Yasmine's help ends by itself."

> **Dev:** "Karim signs in. Can he pull a **Piece** in Mobile app?"
> **Domain expert:** "Only if the owner typed his email on a **Team Member** of Mobile app. If Mobile app is a **Shared Line** and he is not a **Team Member** there, his **Account** only looks."

## Flagged ambiguities

- "value stream" — resolved: renamed **Line**. "Value stream" is a Western Lean term (Womack & Jones, Rother & Shook); Toyota says line (ライン) and calls the map "material and information flow".
- "value flow" and "kanban system" — resolved: both mean **Line**. "Kanban system" is avoided because **Kanban** is the signal, not the whole design.
- "user" was used for the Team Member who moves work — resolved: in the domain this is a **Team Member**; who signs in to Bluebin is an **Account**. "User" is avoided for both.
- "Person" and "worker" — resolved: **Team Member**. "Person" reads as the human, and the human who signs in is an **Account**; a **Team Member** is that human's place in one **Line**. It pairs with **Team Leader**, as at Toyota, and "worker" means a background process in code.
- "piece" vs **Kanban** — resolved: distinct. The **Piece** is the matter; the **Kanban** is the signal that the **Piece** follows.
- "blue bins are configurable" — resolved: the number of **Blue Bins** is configured per **Work Station**; one **Blue Bin** holds one **Piece** (one-piece flow).
- "processing time" — resolved: **Touch Time**.
- "restructured" (Sub-Pieces coming back together) — resolved: **Assembly**.
- Feature / User Story vs **Demand** / **Piece** / **Sub-Piece** — resolved: a Feature is a **Demand**, a User Story is a **Piece**, a platform part (web, iOS, Android) is a **Sub-Piece**. "Feature" and "User Story" are the software team's names, not domain terms.
- "the Demand is one piece" — resolved: a **Demand** is decomposed into **Pieces**, so that **Heijunka** can mix **Pieces** of different **Demands**.
- **Stagnation Time** between two **Work Stations** — resolved: the wait from "Kanban sent" to "pulled in" is the **Starvation Time** of the **Work Station**, not the **Stagnation Time** of the **Piece**. This stops the same wait being counted twice.
- "US" as the start of every Piece name (US-3) — resolved: replaced by the **Demand Code** (CHK-3). "US" came from the **Piece** label of the **Line**, the same for every **Piece**, so it told nothing; and the numbers started again for each **Demand**, so US-3 named several **Pieces** at once. The **Piece Reference** now shows the **Demand**, which matters for the **Product Mix**.
- "a standard size for a User Story" — resolved: no rule. Unlike cars of one model, **Pieces** differ in work content. The Line tool does not size or weight them; the team cuts its **Pieces** and sees the consequences in **Touch Time**, **Takt Gap** and **Andons**.
- "production lead time" (the TPS term for the time a product spends in production) — resolved: **Line Lead Time**. In the Line tool "production" is where a deployed **Piece** runs, so "production lead time" would read as the time after **Deployment**. It ends at **Deployment**, where the **Line** ends, not at **Release**: a **Piece** held for **Release** waits on the **Client**, not on the **Line**.
- "more Pieces is better" — resolved: no. The output of the **Line** is judged against its **Takt Time**: on takt or behind takt. Above it is spare capacity, not an improvement.
- "production" — resolved: two separate events. **Deployment** is when a **Piece** runs in production; **Release** is when the **Client** can use it. A team can deploy behind a flag and release later, for example to release all platforms on one date.
- "release" for a manual reorder of the **Backlog** — avoid: **Release** is the moment the **Client** can use a **Piece**. A manual reorder is a **Deviation** on the **Heijunka Sequence**.
- "held" — resolved: say "held for **Release**" for a deployed **Piece** that waits for its **Release**. A **Piece** in a **Team Member**'s hands is in hand, not held for **Release**.
- Pauses during **Touch Time** — resolved: a **Team Member** transforms one **Piece** at a time, so a new **Piece** pauses the current one only when it is nearer to **Deployment**; otherwise the new **Piece** starts paused. **Touch Time** is net time; the paused time is **Stagnation Time**.
- Time measures and the working calendar — resolved: measures show **Working Time** by default and **Calendar Time** as a second view; **Takt Time** uses **Working Time** only.
- **Takt Time** of a **Demand** vs of the **Line** — resolved: one term, two scopes. The **Takt Time** of the **Line** is computed from all active **Demands**.
- **Heijunka** order — resolved: computed as the **Heijunka Sequence**, released only on a **Kanban** (pull, not a timed pitch), with manual reorder allowed.
- "Heijunka sequencer" — the part of the app that computes the **Heijunka Sequence**; a design name, not a domain term.
- "branch" — resolved: **Branch** is the chain of **Work Stations** between a **Split** and an **Assembly**; "fork" is avoided.
- "skip a Work Station" — resolved (2026-11-20): a **Piece** that does not need a **Work Station** (Design, or the iOS **Branch**) has a **Route** without it, and goes straight past it. It is not a **Deviation**: the **Route** is chosen in the **Backlog**, before the **Piece** enters the **Line**. A **Piece** never waits in a **Blue Bin** of a **Work Station** it skips.
- "sub-assembly" — resolved (2026-11-11): the **Assembly** that closes a nested **Split** is an **Assembly**, the same action at a lower level. No new term.
- **Assembly** — resolved: an explicit action, not a **Work Station**; it has no **Team Members** and no **Blue Bins**.
- "swarm" — resolved: renamed **Help Downstream**, clearer for the team.
- Helping a **Rework** vs **Help Downstream** — resolved: two terms. **Help Downstream** starts from a missing **Kanban** and goes downstream; **Help the Rework** starts from an open **Rework** and goes to the **Piece** where the defect was found. It is open to the **Team Members** of the two **Work Stations** concerned (the one that found the defect and the one that made it), not to the whole **Line**: a wider call is an **Andon**.
- "Final Inspection" of a whole **Demand** — rejected: with **Heijunka**, the **Pieces** of one **Demand** arrive mixed with others, so waiting for the last one adds **Stagnation Time** and breaks the **Takt Time**. It also blocks the upstream **Blue Bins**. Like a car on a Toyota line, each **Piece** is deployed alone.
- UAT of a whole Feature — deferred: the software analogy for Feature-level acceptance comes later.
- **Kanbans** at a **Split** and an **Assembly** — resolved: a **Branch** gets a new **Kanban** only from an **Assembly** of a complete **Piece**, never when its own **Blue Bin** empties alone. A fast **Branch** runs ahead only as a **Deviation**; normally its **Team Members** **Help Downstream**.
- Order of a **Team Member**'s **Kanbans** — resolved: **Rework** first, then downstream first, then the oldest **Kanban**. Finishing beats starting, also when a **Team Member** pulls a new **Piece** upstream while they hold one downstream.
- Where **Rework** happens — resolved: the **Piece** stays downstream and the **Team Member** goes to it. Moving it back ("reopen") would break the **Blue Bin** limits and the **Kanban** counts.
- "her kanban" (the list a **Team Member** sees) — resolved: a **Kanban** is one signal. The **Priority List** belongs to a **Work Station** and holds its **Kanbans** and **Rework**; a **Team Member** sees their **Assignments**.
- "affectation" — resolved: **Assignment**.
- Hard vs soft pull rules — resolved: the pull rules are the norm, and a **Team Member** can break one only as a **Deviation**, with a reason. "Never" in this glossary means "never without a **Deviation**" for the pull rules. A manual reorder of the **Heijunka Sequence** is also a **Deviation**.
- "team leader" — resolved: **Team Leader** answers **Andons**; it does not assign work, so pull stays intact.
- "stop the line" — resolved: an **Andon** stops one **Work Station**; pull then stops the rest of the **Line**, upstream and downstream, by itself.
- "public Line" — resolved: **Shared Line**. No term uses "public".
- "demo" for the **Simulation** — resolved: no. The **Simulation** is off-the-line practice, as in Training Within Industry: a team learns the work there by doing it, with the real rules, where a mistake costs nothing. Showing the Line tool to a visitor is a side effect.
- **Public Workspace** — removed (2026-11-08): the **Simulation** shows the Line tool run to anyone, signed in or not, and no **Line** of a signed-in **Account** starts from the demo data any more.
- "client" — resolved: **Client** is who asks for a **Demand**; who signs in is an **Account**.
- Who makes the **Assignment** — resolved: a **Team Member** takes a **Kanban** (pull); **Rework** goes to its author by default; the team can reassign. No team lead pushes work.
