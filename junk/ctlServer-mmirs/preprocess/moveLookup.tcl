
# @purpose	Load the move lookup (starbase) data into array
#		::MoveLookup_DATA for the given coordinate system.
proc ParseCSLookup {csName sbt} {

	global MoveLookup_DATA
	upvar $sbt sbTable

	set axNames [lrange [lindex [starbasetolist sbTable] 0] 1 end]
	set rowSet  [lrange         [starbasetolist sbTable]    1 end]
	array set axOrder {}

	# determine order of row data..
	# SHOULD look like {L S}, but might be mis-ordered
	# TODO: eww
	set order 0

	if [info exists ::AllMotors] {
		foreach {cn X mn Y} $::AllMotors {
			if {$csName eq $cn} {
				#puts "csNAme: $csName mn: $mn order: $order"
				set axOrder($mn) $order
				incr order
			}
		}
	} else {
		foreach mn $axNames {
			#puts "else csNAme: $csName mn: $mn order: $order"
			set axOrder($mn) $order
			incr order
		}
	}

	# grab row data
	foreach row $rowSet {
		set rowName [lindex $row 0]
		set rowData [lrange $row 1 end]

		# Make sure there are axis-alaised positions.
		# Convert a table row like this:
		#	name    	L	S
		#	----    	-	-
		#	halfopen	11.2	323.5
		# Into this:
		#	name    	L       	S
		#	----    	-       	-
		#	halfopen	halfopen_L	halfopen_S
		#	halfopen_L	11.2
		#	halfopen_S	323.5
		set newRowData ""

		# add move definition for CS
		set ordRowData $rowData
		foreach rowItem $rowData axis $axNames {
			if { $csName eq "mos" } {
				puts "ordRowData: $ordRowData"
				puts "cs lreplace: axis: $axis axorder: $axOrder($axis)"
			}
			set ordRowData [lreplace $ordRowData \
			$axOrder($axis) $axOrder($axis) $rowItem]
		}

		set MoveLookup_DATA($csName,$rowName) $ordRowData

		# add move definition for motor
		foreach rowItem $rowData axis $axNames {

			#puts "rowItem: $rowItem axis: $axis"
			# It's not a number, carry on.
			if [catch {expr $rowItem + 1.0}] {
				lappend newRowData $rowItem
				continue
			} 

			# record new alias, add lookup to data/table
			set MoveLookup_DATA($csName,${rowName}_$axis) $rowItem
			lappend newRowData ${rowName}_$axis
		}

		#puts "newRowData: $newRowData"
		#puts "oldRowData: $rowData"
		# reset the rowData to alias-complete listing
		set rowData $newRowData

		# create 'pos' command for direct movement
		append ::ServCode [subst {
			msg_srvproc \$PSERV ${rowName}pos { } \
			"controller::move $csName $rowData"
		}]
	}
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# @purpose	Load the move lookup (starbase) data into array
#		::MoveLookup_DATA for the given coordinate system.
proc readCSLookup {csName csFile} {

	# If the file doesn't exist, just return.
	starbase_init sbtable

	puts "readCSLookup: csName: $csName csFile: $csFile"
	if [catch {starbase_read sbtable $csFile}] \
		return

	puts "parseCSLookup: csName: $csName "
	preprocess::ParseCSLookup $csName sbtable
}
