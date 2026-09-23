import '../config.dart';

const holdMinutesError = 'Enter whole minutes from ${Config.holdMin} to ${Config.holdMax}.';

bool isAllowedHold(int minutes) => minutes >= Config.holdMin && minutes <= Config.holdMax;

/// Radix 10 on purpose: without it `int.tryParse` reads "0x10" as 16.
int? parseHoldMinutes(String input) => switch (int.tryParse(input, radix: 10)) {
      final minutes? when isAllowedHold(minutes) => minutes,
      _ => null,
    };
