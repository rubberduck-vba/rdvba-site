Attribute VB_Name = "Dates"
Attribute VB_Description = "Writes dates the way the site's JSON has them."
'@Folder("Site")
'@ModuleDescription("Writes dates the way the site's JSON has them.")
Option Explicit

' A date in UTC as ISO 8601, with its Z: a Date has no time zone, and a browser reads a text without one as local time.
Public Function Utc(ByVal moment As Date) As String
    Utc = Format$(moment, "yyyy-mm-dd") & "T" & Format$(moment, "hh:nn:ss") & "Z"
End Function
