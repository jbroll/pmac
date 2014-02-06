namespace eval preprocess {
	source                      setup/default.setup
	source                   setup/filterElev.setup
	source                    setup/filterArm.setup
	source                     setup/maskElev.setup
	source                      setup/maskArm.setup
	source                 setup/grating1Tilt.setup
	source                  setup/grating1Arm.setup
	source                 setup/grating2Tilt.setup
	source                  setup/grating2Arm.setup
	source                         setup/wfsX.setup
	source                         setup/wfsY.setup
	source                     setup/wfsFocus.setup
	source                  setup/guide1Focus.setup
	source                  setup/guide2Focus.setup
	source                  setup/guideSFocus.setup
	source                      setup/guide1X.setup
	source                      setup/guide2X.setup
	source                      setup/guideSX.setup
	source           setup/shutter1LargeBlade.setup
	source           setup/shutter1SmallBlade.setup
	source           setup/shutter2LargeBlade.setup
	source           setup/shutter2SmallBlade.setup

	source index.pcode
	source plc.pcode
	source programs.pmac
}
