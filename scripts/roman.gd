class_name Roman
## Roman numerals and Latin month names for display.

const MONTHS := [
	"Ianuarius", "Februarius", "Martius", "Aprilis", "Maius", "Iunius",
	"Iulius", "Augustus", "September", "October", "November", "December",
]

const NUMERALS := [
	[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"],
	[100, "C"], [90, "XC"], [50, "L"], [40, "XL"],
	[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"],
]


## Romans had no zero; "nulla" is what they wrote instead.
static func numeral(value: int) -> String:
	if value <= 0:
		return "nulla"

	var result := ""
	for pair in NUMERALS:
		while value >= pair[0]:
			result += pair[1]
			value -= pair[0]
	return result


static func date(day: int, month: int, year: int) -> String:
	return "%s %s · %s" % [numeral(day), MONTHS[clampi(month, 1, 12) - 1], numeral(year)]
