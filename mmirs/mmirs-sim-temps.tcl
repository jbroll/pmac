#!/data/mmti/bin/tclkit8.6
#
package require Tk

source /data/mmti/src/msg/msg.tcl
source /data/mmti/src/mmtitcl/layout.tcl

msg_server  POWSMMIRS 
#
set    mosWheelAmp_Temp	273
set dekkerWheelAmp_Temp	273
set   gateValveAmp_Temp	273
set  grismWheelAmp_Temp	273
#
msg_publish POWSMMIRS    mosWheelAmp_Temp    mosWheelAmp_Temp
msg_publish POWSMMIRS dekkerWheelAmp_Temp dekkerWheelAmp_Temp
msg_publish POWSMMIRS   gateValveAmp_Temp   gateValveAmp_Temp
msg_publish POWSMMIRS  grismWheelAmp_Temp  grismWheelAmp_Temp

msg_allow   POWSMMIRS *
msg_up      POWSMMIRS


msg_server  ILOCKMMIRS
#
set gate_valve_enabled   1
set ambient_temp	273
#
msg_publish ILOCKMMIRS gate_valve_enabled gate_valve_enabled
msg_publish ILOCKMMIRS ambient_temp ambient_temp

msg_allow   ILOCKMMIRS *
msg_up      ILOCKMMIRS


msg_server  PULZMMIRS
#
set scicamera on
#
msg_publish PULZMMIRS  scicamera scicamera
#
msg_srvproc PULZMMIRS  scicamera { state } { set  ::scicamera $state }

msg_allow   PULZMMIRS *
msg_up      PULZMMIRS


msg_server  TEMPMMIRS
#
set mosPressure	1
set camPressure 1

msg_publish TEMPMMIRS mosPressure mosPressure
msg_publish TEMPMMIRS camPressure camPressure
#
set  mosheaterTemp	273
set  camheaterTemp	273
set  detheaterTempA	273
set gateheaterTemp	273
#
msg_publish TEMPMMIRS  mosheaterTemp  mosheaterTemp 
msg_publish TEMPMMIRS  camheaterTemp  camheaterTemp  
msg_publish TEMPMMIRS  detheaterTempA detheaterTempA 
msg_publish TEMPMMIRS gateheaterTemp gateheaterTemp 
#
set  mosheaterSetpt	273
set  camheaterSetpt	273
set  detheaterSetpt	273
set gateheaterSetpt	273
#
msg_publish TEMPMMIRS  mosheaterSetpt  mosheaterSetpt 
msg_publish TEMPMMIRS  camheaterSetpt  camheaterSetpt 
msg_publish TEMPMMIRS  detheaterSetpt  detheaterSetpt 
msg_publish TEMPMMIRS gateheaterSetpt gateheaterSetpt 
#
msg_srvproc TEMPMMIRS  mosheaterSetpt { setpt } { set  ::mosheaterSetpt $setpt }
msg_srvproc TEMPMMIRS gateheaterSetpt { setpt } { set ::gateheaterSetpt $setpt }
#
set cryoTemp		273
set cryoSetpt		273
set grismHousingBackCover 273
#
msg_publish TEMPMMIRS  cryoTemp cryoTemp
msg_publish TEMPMMIRS  cryoSetpt cryoSetpt
msg_publish TEMPMMIRS  grismHousingBackCover grismHousingBackCover
#
set camheaterRateOnOff false
#
msg_publish TEMPMMIRS  camheaterRateOnOff camheaterRateOnOff
#
msg_allow   TEMPMMIRS *
msg_up      TEMPMMIRS

msg_server  MMICE
#
msg_publish MMICE msk msk
#
msg_srvproc MMICE tarupdate {} {}
msg_srvproc MMICE observe   { filter grating mask azoff eloff exptime } { }

msg_allow   MMICE *
msg_up      MMICE

msg_client    PMACMMIRS
#
set    mosWheelOLop 1
set dekkerWheelOLop 1
set  grismWheelOLop 1
set   gateValveOLop 1
#
msg_subscribe PMACMMIRS    mosWheelOLop    mosWheelOLop 
msg_subscribe PMACMMIRS dekkerWheelOLop dekkerWheelOLop 
msg_subscribe PMACMMIRS  grismWheelOLop  grismWheelOLop 
msg_subscribe PMACMMIRS   gateValveOLop gateValveOLop 

layout -in . -subst {
	-sticky news
	-entry.width 10

	@ InterLock	~ "Gate Valve" -variable gate_valve_enabled @ Ambient = ambient_temp x ~ "Cooling MOS" -variable coolingmos -anchor w -
    &   x               x                                           x         x              x ~ "Cooling Cam" -variable coolingcam -anchor w -

    &   @ "Heater"      ~ "Camera Heater" -variable camheaterRateOnOff x      x              x ~ "Pumping" -anchor w -
    &   @ {}
    &	x		@ MOS	           @ Dekker	         @ Grism              @ Gate -
    &	@ "Amp Temp"    = mosWheelAmp_Temp = dekkerWheelAmp_Temp = grismWheelAmp_Temp = gateValveAmp_Temp -

    &   x               @ MOS              @ Camera              @ Detector           @ Gate -		 @ Cryo
    &   @ "Temperature" = mosheaterTemp    = camheaterTemp       = detheaterTempA     = gateheaterTemp -   = cryoTemp
    &   @ "Set Point"   = mosheaterSetpt   = camheaterSetpt      = detheaterSetpt     = gateheaterSetpt -  = cryoSetpt
    &   @ "Presure"     = mosPressure      = camPressure
}

# Adjust the temperature of an amp up or
# down depending on whether it is on or off.
#
proc amptemp { Amp Ambient } {
	upvar #0 ${Amp}OLop     olop
	upvar #0 ${Amp}Amp_Temp amp
	upvar #0 $Ambient       ambient

    if { $olop } {
	if { $amp > $ambient } {
	    set amp [format %.3f [expr $amp - .1]]
	}
    } else { 
	set amp     [format %.3f [expr $amp + .5]]
    }
}


proc mmirs-simulate {} {
    if { [catch {
	amptemp    mosWheel 	mosheaterTemp
	amptemp dekkerWheel 	mosheaterTemp
	amptemp  grismWheel	camheaterTemp
	amptemp   gateValve	camheaterTemp

	if {  $::mosheaterSetpt >  $::mosheaterTemp } {
	    set ::mosheaterTemp  [expr  $::mosheaterTemp + 1]
	} else {
	    set ::mosheaterTemp  [expr  $::mosheaterTemp - 1]
	}
	if { $::gateheaterSetpt > $::gateheaterTemp } {
	    set ::gateheaterTemp [expr $::gateheaterTemp + 1]
	} else {
	    set ::gateheaterTemp [expr $::gateheaterTemp - 1]
	}
    } reply] } { puts $reply }


    after 1000 mmirs-simulate
}

mmirs-simulate
