Here is an excerpt of the 2026 FIFA World Cup (https://www.google.com/search?kgmid=%2Fm%2F0r4xs1m&q=2026+FIFA+World+Cup+in+United+States%2C+Canada%2C+and+Mexico) (hosted across the United States, Canada, and Mexico) written in MicroFootball.TXT format. [1] (/goto?url=CAESpAEBxCJF18K0XnScVR_c-Lip3kdjKecAw09timqU-uaOYOzUWIyJgd341P0z3_Jz41idZOhiTnf4EV749gs7utngO4ACZTtg9uAgzuJ-NZwUVoD3kqkTVABGYZ5-jNstDrT3vdYovHOiJFWUomQ0Lw2I-3yp2le-RbOkcyvOnVJLhgYareAnzlRYMc4hyEvzrnXlz8qyKTd7VXZfL-UWHEfpv2z9xg)
This example demonstrates how the format handles multi-timezone North American kickoffs (-04:00 EDT, -05:00 CDT, -06:00 CST, -07:00 PDT), 12-group headers (▫), knockout stages (▪), extra time (aet), penalty shootouts ((4-3 pen)), and @ Venue, City tags. [1] (/goto?url=CAESpAEBxCJF18K0XnScVR_c-Lip3kdjKecAw09timqU-uaOYOzUWIyJgd341P0z3_Jz41idZOhiTnf4EV749gs7utngO4ACZTtg9uAgzuJ-NZwUVoD3kqkTVABGYZ5-jNstDrT3vdYovHOiJFWUomQ0Lw2I-3yp2le-RbOkcyvOnVJLhgYareAnzlRYMc4hyEvzrnXlz8qyKTd7VXZfL-UWHEfpv2z9xg), [2] (https://support.google.com/knowledgepanel/answer/9787176)

worldcup_2026.micro.txt

text
# FIFA World Cup 2026 - USA, Canada & Mexico
# 48 Teams | 104 Matches | 2026-06-11 to 2026-07-19
Timezone:: -04:00

▪ Group Stage

▫ Group A
[2026-06-11]
  13:00-06:00  Mexico {MEX}   2-0   South Africa {RSA}   @ Estadio Azteca, Mexico City
               (Quiñones 9', Jiménez 68'; )
  20:00-06:00  South Korea {KOR}   2-1   Czechia {CZE}   @ Estadio Akron, Guadalajara

▫ Group G
[2026-06-26]
  20:00-07:00  New Zealand {NZL}   1-5   Belgium {BEL}   @ BC Place, Vancouver
  20:00-07:00  Egypt {EGY}   1-1   Iran {IRN}   @ Lumen Field, Seattle

▫ Group J
[2026-06-27]
  21:00-05:00  Algeria {ALG}   3-3   Austria {AUT}   @ Arrowhead Stadium, Kansas City
  21:00-05:00  Jordan {JOR}   1-3   Argentina {ARG}   @ AT&T Stadium, Arlington

▫ Group L
[2026-06-27]
  17:00-04:00  Panama {PAN}   0-2   England {ENG}   @ MetLife Stadium, East Rutherford
  17:00-04:00  Croatia {CRO}   2-1   Ghana {GHA}   @ Lincoln Financial Field, Philadelphia

▪ Knockout Stage

▫ Round of 16
[2026-07-07]
  13:00-07:00  Switzerland {SUI}   0-0 (4-3 pen)   Colombia {COL}   [HT 0-0, FT 0-0, AET 0-0]   @ BC Place, Vancouver

▫ Quarter-finals
[2026-07-09]
  16:00-04:00  France {FRA}   2-0   Morocco {MAR}   @ Gillette Stadium, Foxborough

[2026-07-10]
  12:00-07:00  Spain {ESP}   2-1   Belgium {BEL}   [HT 1-1]   @ SoFi Stadium, Inglewood
               (Fabián Ruiz 31', Merino 88'; De Ketelaere 43')

[2026-07-11]
  17:00-04:00  Norway {NOR}   1-2 aet   England {ENG}   [HT 0-0, FT 1-1]   @ Hard Rock Stadium, Miami Gardens
  20:00-05:00  Argentina {ARG}   3-1 aet   Switzerland {SUI}   [HT 1-0, FT 1-1]   @ Arrowhead Stadium, Kansas City
               (Mac Allister 10', Alvarez 98', Martínez 114'; Ndoye 67')

▫ Semi-finals
[2026-07-14]
  14:00-05:00  France {FRA}   0-2   Spain {ESP}   [HT 0-1]   @ AT&T Stadium, Arlington
               (; Oyarzabal 34' pen, Pedro Porro 78')

[2026-07-15]
  15:00-04:00  England {ENG}   1-2   Argentina {ARG}   [HT 0-0]   @ Mercedes-Benz Stadium, Atlanta
               (Gordon 55'; Fernández 86', Martínez 90+2')

▫ Third-place Play-off
[2026-07-18]
  17:00-04:00  France {FRA}   4-6   England {ENG}   @ Hard Rock Stadium, Miami Gardens

▫ Final
[2026-07-19]
  15:00-04:00  Spain {ESP, C}   1-0 aet   Argentina {ARG}   [HT 0-0, FT 0-0]   @ MetLife Stadium, East Rutherford
               (Ferran Torres 104'; )
Use code with caution.

How the Racc Parser Processes This File

• Cross-Continent Kickoff Sorting: Even though East Coast matches (-04:00 in East Rutherford and Atlanta), Central matches (-05:00 in Arlington and Kansas City), Mexico matches (-06:00 in Mexico City), and West Coast matches (-07:00 in Inglewood and Vancouver) appear in the same file, kickoff_at converts every entry into an exact Time object so simultaneous final group-stage games align properly.
• Clean Extra-Time & Shootout Metadata: In the Round of 16 (Switzerland 0-0 (4-3 pen)) and the Final (Spain 1-0 aet), [HT 0-0, FT 0-0] separates regulation time from extra time and penalties without overloading parentheses.
• Champion Tagging: Adding {ESP, C} on the Final line preserves Spain's country code while recording their tournament champion status (C) inside home[:qualifiers].
