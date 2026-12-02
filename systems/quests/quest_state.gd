class_name QuestState
extends RefCounted
## Where a quest stands (QuestLog.state).

const LOCKED := "locked"   # its trader isn't here yet, or it follows another quest
const ACTIVE := "active"
const READY := "ready"     # every objective met: claim it
const DONE := "done"
