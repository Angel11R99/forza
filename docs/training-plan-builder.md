# Training plan selection rules

`TrainingPlanBuilder` uses an intentionally simple split: up to three sessions
are full body; four or more alternate upper and lower body by the selected
weekday order. The current catalog groups movements by a broad focus and
filters available equipment and excluded movement IDs before building a
session.

The previous builder silently fell back to every available movement when a
session had no candidate in its selected upper/lower split. That could put
upper-body work into a lower-body day when the person's available equipment or
movement exclusions removed every lower-body candidate. It now leaves that
session partial; onboarding already reports days with no compatible movements
and prompts the person to review equipment.

Exercise detail alternatives now keep the same catalog muscle group and, when
both records provide one, the same primary target. An explicit alternative
link cannot bypass those compatibility checks.

These are deterministic product heuristics, not clinical or universal training
prescriptions. The broader split, pattern metadata, load/volume rules, recovery
model, and trainer review still require the audit and validation listed in
issue #164.
