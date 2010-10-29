#var gratingTiltScale   [expr 3.1111   * 1000]
#	iPosFeedback=	DLR#3501
#	iVelFeedback=	DLR#3501

var gratingTiltAxisScale [format %.3f [expr 5.714285 * 1000]]


#var gratingTiltAxisScale [format %.3f [expr 5.681906 * 1000 * 17.6]]
#	iJogSpeed    =      50


axset gratingTiltAxis {
        Brake       ->  Y:DLR#78204,23
        AmpEnbl     ->  X:DLR#78205,14
	
	iMotorActive=	   1
	iFlagAddr   =	DLR#78200
	iDACOut     =	DLR#78202
	iPosFeedback=	DLR#3502
	iVelFeedback=	DLR#3502

	iMaxVel     =   500
	iMaxAcc     =   1200
	iFolError   =   32000
	iFolWarning =   32000
	iDeadFactor =      0
	iInPosBand  =    2000

	iPropGain   =   30000
	iDerivGain  =     200
	iVelFeed    =     200
	iIntegGain  =    2000
	iIntegLim   =  819400

	iJogSpeed    =      2


	AccTime     =      50
	AccSCur     =      25
	FeedRate    =       1

	HomeOff     =       1
	HomeSpeed   =       .50
	LimNudge    =       4
	HomeToFlags =       0
	HomeToPLimit= 	    1
	HomeToMLimit= 	    1
}
