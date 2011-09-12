namespace eval preprocess {
	source                      setup/default.setup
	source               setup/filterElevAxis.setup
	source                setup/filterArmAxis.setup
	source                 setup/maskElevAxis.setup
	source                  setup/maskArmAxis.setup
	source             setup/grating1TiltAxis.setup
	source              setup/grating1ArmAxis.setup
	source             setup/grating2TiltAxis.setup
	source              setup/grating2ArmAxis.setup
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

	source plc.pcode
	source programs.pmac
}
