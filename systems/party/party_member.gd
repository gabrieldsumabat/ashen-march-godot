class_name PartyMember
extends RefCounted

var id := 0
var name := ""
var is_host := false
var in_raid := false
var outcome := ""            # "" while up; then "extracted", "died" or "left"
var dropped_in := false      # joined a raid already in progress
var start_id := ""
