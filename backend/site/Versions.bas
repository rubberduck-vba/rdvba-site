Attribute VB_Name = "Versions"
Attribute VB_Description = "The site's version, and the versions of what it is built, tested and run with."
'@Folder("Site")
'@ModuleDescription("The site's version, and the versions of what it is built, tested and run with.")
Option Explicit

' tools/Get-Platform.ps1 reads these constants and installs exactly these releases: no other file states a version.
Public Const SiteVersion As String = "0.1.0"
Public Const PlatformVersion As String = "0.6.0-alpha"
Public Const WebVersion As String = "0.4.0-alpha"
Public Const UnitTestingVersion As String = "0.1.2-alpha"
