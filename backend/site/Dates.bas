Attribute VB_Name = "Dates"
Attribute VB_Description = "Reads and writes dates the way the site's JSON has them."
'@Folder("Site")
'@ModuleDescription("Reads and writes dates the way the site's JSON has them.")
Option Explicit

' A date in UTC as ISO 8601, with its Z: a Date has no time zone, and a browser reads a text without one as local time.
Public Function Utc(ByVal moment As Date) As String
    Utc = Format$(moment, "yyyy-mm-dd") & "T" & Format$(moment, "hh:nn:ss") & "Z"
End Function

' The date of a text such as 2026-01-31T08:05:09, which is how the published content has it. CDate reads a date and a time with a space between them.
Public Function FromText(ByVal text As String) As Date
    FromText = CDate(Replace(text, "T", " "))
End Function
