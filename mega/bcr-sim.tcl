#!/data/mmti/bin/tclkit
#

source /data/mmti/src/msg/msg.tcl

set ::env(BCR) $::env(MAGMBCR)

msg_server    BCR

msg_client    PMACMEGA
msg_subscribe PMACMEGA topName name1
msg_subscribe PMACMEGA botName name2

array set BARS {
    1,bcr1	SLOAN_U
    1,bcr2	SLOAN_G
    1,bcr3	empty

    2,bcr1	SLOAN_R
    2,bcr2	SLOAN_I
    2,bcr3	SLOAN_Z
    2,bcr4	empty
}

msg_srvproc BCR barcode { bcr } {
    set bar "no read"

	puts $bcr

    catch { set bar $::BARS($bcr,[set ::name$bcr]) } reply; puts $reply
    return $bar
}
msg_srvproc BCR barcode1 { op } { barcode 1 }
msg_srvproc BCR barcode2 { op } { barcode 2 }

msg_up      BCR

vwait forever

