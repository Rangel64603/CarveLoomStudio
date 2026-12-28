# CarveLoom Studio Laser Safety Guide

CarveLoom Studio controls a laser engraver. A laser can permanently damage eyes,
ignite materials and create toxic fumes. The operator is responsible for the
machine, the material, the workspace and every person nearby.

## 1. Laser class and eye protection

- The Feungsake F90 is a 90 W-class diode module with approximately 11 W optical
  output at 455 nm. Diode lasers of this power are dangerous.
- Use certified laser safety glasses rated for the laser wavelength and optical
  density. Ordinary sunglasses, tinted plastic and welding goggles are not
  suitable for 455 nm diode lasers unless explicitly rated for them.
- Never look into the beam or its specular reflection. Reflections from metal,
  glass, polished stone and glossy acrylic can be as dangerous as the direct
  beam.
- Keep the enclosure closed while the laser is armed. A certified laser
  enclosure with an interlock is strongly recommended.

## 2. Fire safety

- Never leave the laser unattended while it is firing. Stay close enough to
  press the emergency stop or turn off the power.
- Remove paper, cloth, solvents, aerosol cans and other flammable material from
  the work area.
- Use air assist where appropriate and keep the work area clean. Cutting or
  engraving some materials (vinyl, PVC, some plastics, treated wood) produces
  corrosive or toxic fumes. Do not engrave materials you cannot identify.
- Keep a suitable fire extinguisher nearby and know how to use it. Do not use
  water on an energised electrical fire.
- A smoke detector and ventilation are recommended. Vent fumes outside,
  preferably through a dedicated exhaust.

## 3. Electrical safety

- Use the power supply and wiring supplied or approved for the machine. Do not
  operate with damaged insulation, loose connectors or exposed mains wiring.
- Keep liquids away from the controller, power supply and laser module.
- MKS DLC32 V2 and its stepper drivers can get warm. Provide airflow and do not
  cover the electronics.

## 4. Work area and machine setup

- Check the full length of every cable and the mechanical travel of X, Y and Z
  before the first job. Remove tools, clamps and debris from the motion range.
- Configure the controller for the real work area. In GRBL, verify travel
  limits (`$130`–`$132`), maximum rates (`$110`–`$112`), steps per millimetre
  (`$100`–`$102`) and the correct laser mode (`$32=1`). Do not copy settings
  for a different machine.
- Enable hard limits (`$21`), soft limits (`$20`) or homing (`$22`) only when
  the matching switches are present and wired correctly. A wrong homing
  direction can drive an axis into the frame.
- Check the focus distance for the F90 fixed-focus module. Do not lower the Z
  axis into the workpiece, the bed or the frame.
- The MKS TS35-R screen is a separate operator interface. It does not replace
  the laser safety rules. Do not change the controller configuration from the
  screen while CarveLoom Studio is streaming a job.

## 5. First test

1. Disconnect the laser or set the power to a safe test mode.
2. Confirm the machine is homed or set the work origin manually.
3. Air-test the job with a low power and a scrap sample.
4. Confirm the laser turns off on every rapid move and at the end of the job.
5. Verify the emergency stop and main power switch work.

The "Hold to fire" test button is only for focusing and checking the beam
position. Point it at a safe test surface, not at people, animals, reflective
objects or flammable material. Release the button immediately after the test.

## 6. 3D relief and Z-axis work

The Z-layered relief mode is experimental. It lowers Z once per layer and may
drive the lens into the material if the origin, layer step or layer count is
wrong. Use a positive Z clearance, verify the Z software limits and keep a hand
near the power switch for the first test. Flat engraving jobs do not change Z.

## 7. Network and Bluetooth

- USB, Wi-Fi and Bluetooth LE connections control a machine that emits laser
  radiation. Use only a trusted local network and trusted devices.
- A BLE UART module or Wi-Fi bridge adds another point of failure. Confirm that
  the controller receives a laser-off command when the connection drops.
- Do not expose the controller to the public internet. The app uses local
  connections only and has no cloud relay.

## 8. What CarveLoom Studio does not do

CarveLoom Studio does not enclose the laser, certify a material, replace the
machine's emergency stop, or guarantee that a generated G-code file is safe for
your machine. Always review the preview, the work origin and the G-code before
running a new job. The software is provided with no warranty; see `LICENSE`.

More information: [Project page](https://github.com/Rangel64603/carveloom-studio).
