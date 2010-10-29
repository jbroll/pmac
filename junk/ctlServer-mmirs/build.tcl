#!/usr/bin/env tclsh8.5

lappend auto_path $env(MMTITCL) .

source $env(MMTITCL)/starbase.tcl
#=======================================================#
# GLOBAL SETTINGS                                       #
#=======================================================#

set devTree  "[exec pwd]/.."
set servDir  $devTree/ctlServer
set progDir  $devTree/programs
set setupDir $devTree/conf
#set etcDir   /data/mmti/etc/mmirs/pmacctl
set commDir  $servDir/comm
set execDir  $servDir/../exec

set ServCode  ""
set ServProcs ""
set ServVars  ""

set setup ""

#=======================================================#
# ARGUMENTS                                             #
#=======================================================#

parseArgv {
Syntax:  $::exName <arguments>
    -help                   display this listing
    -setup <name>           using setup definition provided
    -stdout                 generate PMAC code to standard output
    -clients                create server- & client-side programs
    -sim \[server|pmac|none] pmac simulation level ---broken---
} {
	{arg  -setup   setup       -required     }
	{bool -stdout  toUser      -default false}
	{bool -clients makeClients -default false}
	{arg  -sim     simLevel    -default none }
}

#=======================================================#
# SYSTEM RUN CODE                                       #
#=======================================================#

# Make sure arg '-setup' was given.
if [string equal $setup ""] {
	puts "You must provide a setup name, eg: -setup binospec"
	showHelp
}

set etcDir   $env(MMTIETC)/$setup/pmacctl
# Sync MMTIETC and setup .tab files
mmtietc sync $setup/pmacctl/ $setupDir/ *.{tab,transform}


# Generate PMAC code.
source comm.tcl
source preprocess.tcl
preprocess::compile

puts "$setup: used DPRAM from $[format %x $preprocess::DPRAM_BaseAddr] to $[format %x $preprocess::DPRAM_NextAddr] of $[format %x $preprocess::DPRAM_MaxAddr]"
# Case: toUser
if {$toUser} {
	puts $::PMAC_CODE
}
