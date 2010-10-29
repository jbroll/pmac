# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# @purpose	Recursively lookup a value for the given
#		movement tag-name in the move position array.
proc moveCSLookupN { csName tag N } {
	global MoveLookup_DATA
	# If tag is '-' or 'home' or a number, just return it.
	if {$tag eq "-" || $tag eq "home" || ![catch {expr $tag + 1.0}]} {
		return $tag
	}

	# Otherwise, look it up in the array.
	if {![info exists MoveLookup_DATA($csName,$tag)]} {
		error "Element '$tag' not in '$csName' lookup table."
	}

	return [moveCSLookupN $csName [lindex $MoveLookup_DATA($csName,$tag) $N] $N]
}
proc moveCSLookup {csName axisnames {tag ""}} {
	global MoveLookup_DATA

	# Help them out, if csName tag provided, we can fill in axisnames.
	if {$tag eq ""} {
		set tag $axisnames
		set axisnames ""

		foreach {cNam cNum mNam mNum} $::AllMotors {
			if {$csName ne $cNam} continue
			lappend axisnames $mNam
		}
	}

	# If tag is '-' or 'home' or a number, just return it.
	if {$tag eq "-" || $tag eq "home" || ![catch {expr $tag + 1.0}]} {
		return $tag
	}

	# If it's a list, ex {myTag 123.45 yourTag}, call recursively.
	set tag [join $tag]

	if {[llength $tag] > 1} {
		if { [llength $tag] != [llength $axisnames] } {
		 	error "A position list must match the number of axes in the CS"
		}
		set N 0
		foreach el $tag {
			lappend retVal [moveCSLookupN $csName ${el} $N]
			incr N
		}
		return [join $retVal]
	}

	# If tag is '-' or 'home' or a number, just return it.
	if {$tag eq "-" || $tag eq "home" || ![catch {expr $tag + 1.0}]} {
		return $tag
	}

	# Otherwise, look it up in the array.
	if {![info exists MoveLookup_DATA($csName,$tag)]} {
		error "Element '$tag' not in '$csName' lookup table."
	}

	return [moveCSLookup $csName $axisnames $MoveLookup_DATA($csName,$tag)]
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# @purpose	Allow for client upload of new CSLookup table.
# NOTE: We cannot use msg_srvproc because we need 'sock' for starbase_readfp. =(
msg_register $PSERV importCSLookup "" [namespace current]::importCSLookup
proc importCSLookup {s sock msgid cmd csName fname  } {

	global   MoveLookup_DATA
	variable PSERV

        #array unset  MoveLookup_DATA "mos,*_WHEEL"
	starbase_init   sbtable
	#starbase_readfp sbtable $sock
	starbase_read sbtable $fname
	#set csName [starbase_hdrget sbtable csName]

	preprocess::ParseCSLookup $csName sbtable

	msg_ack $sock $msgid ""
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# @purpose	Allow for client upload of new CSLookup commands.
# NOTE: We cannot use msg_srvproc because we need 'sock' for starbase_readfp. =(
msg_register $PSERV uploadCSLookup "" [namespace current]::uploadCSLookup
proc uploadCSLookup {s sock msgid cmd} {

	global   MoveLookup_DATA
	variable PSERV

	starbase_init   sbtable
	starbase_readfp sbtable $sock
	set csName [starbase_hdrget sbtable csName]

	preprocess::ParseCSLookup $csName sbtable

	msg_ack $sock $msgid ""
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# @purpose	Allow for client upload of new CSLookup commands (OLD format).
# NOTE: We cannot use msg_srvproc because we need 'sock' for starbase_readfp. =(
msg_register $PSERV uploadCSLookup_OLD "" [namespace current]::uploadCSLookup_OLD
proc uploadCSLookup_OLD {s sock msgid cmd csName conflst} {

	variable PSERV

	array set config $conflst
	starbase_init   sbtable
	starbase_readfp sbtable $sock

	# create column lookup array
	array set colnum ""
	starbase_foreachcol sbtable {
		set colnum([starbase_colname sbtable $col]) $col
	}

	# if 'define' in config, reassign element names
	if [info exists config(define)] {
		foreach {colname redefn} $config(define) {

			set col [starbase_colnum sbtable $colname]

			# create new value lookup array
			array set newval ""
			foreach {old new} $redefn {
				set newval($colname,$old) $new
			}

			# run through the table, attempt reassignment
			starbase_foreachrow sbtable {
				set coldata [starbase_get sbtable $row $col]
				if ![info exists newval($colname,$coldata)] continue
				starbase_set sbtable $row $col $newval($colname,$coldata)
			}
		}
	}

	# if 'setup' in config, remove non-setup rows
	if [info exists config(setup)] {

		set setup_colname [lindex $config(setup) 0]
		set setup_target  [lindex $config(setup) 1]
		set col           [starbase_colnum sbtable $setup_colname]

		set delrows ""
		starbase_foreachrow sbtable {
			# if target matches, keep this row
			set thistarget [starbase_get sbtable $row $col]
			if [string equal $setup_target $thistarget] \
				continue

			lappend delrows $row
		}

		# delete rows not in this setup, from last to first
		foreach rownum [lsort -decreasing $delrows] {
			starbase_rowdel sbtable $rownum
		}

		# delete the setup column (now that it's filtered)
		starbase_coldel sbtable $col
	}

	# transpose
	starbase_transpose sbtable

	# set the first column name to 'name'
	starbase_colname sbtable 1 name

	# FINALLY(!!) we can pass this to the parser
	preprocess::ParseCSLookup $csName sbtable
	msg_ack $sock $msgid ""
}
