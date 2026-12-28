import 'package:carveloom_studio/models/grbl_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses an idle GRBL status report', () {
    final status = GrblStatus.parse(
      'Idle|MPos:10.000,20.500,-1.250|FS:1200,255|Pn:XY',
    );
    expect(status, isNotNull);
    expect(status!.state, MachineRunState.idle);
    expect(status.machinePosition.x, 10.0);
    expect(status.machinePosition.y, 20.5);
    expect(status.machinePosition.z, -1.25);
    expect(status.feed, 1200);
    expect(status.spindle, 255);
    expect(status.pins, 'XY');
  });

  test('parses WPos when MPos is missing', () {
    final status = GrblStatus.parse('Hold:0|WPos:0.000,1.000,2.000|FS:0,0');
    expect(status!.state, MachineRunState.hold);
    expect(status.machinePosition.x, 0);
    expect(status.machinePosition.y, 1);
    expect(status.machinePosition.z, 2);
    expect(status.workPosition!.z, 2);
  });

  test('rejects reports without a position', () {
    expect(GrblStatus.parse('Idle|FS:0,0'), isNull);
    expect(GrblStatus.parse('Idle|MPos:bad,0,0'), isNull);
  });

  test('maps alarm and unknown states', () {
    final alarm = GrblStatus.parse('Alarm:1|MPos:0,0,0|FS:0,0');
    expect(alarm!.state, MachineRunState.alarm);
    final unknown = GrblStatus.parse('Weird|MPos:0,0,0');
    expect(unknown!.state, MachineRunState.unknown);
  });
}
