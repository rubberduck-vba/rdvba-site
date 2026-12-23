Attribute VB_Name = "AboutControllerTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

'@TestMethod("About")
Public Sub About_GivesTheSitesVersion()
    Dim controller As Site.AboutController
    Set controller = New Site.AboutController

    Assert.AreEqual Site.Versions.SiteVersion, controller.About.site
End Sub

'@TestMethod("About")
Public Sub About_GivesThePlatformsVersion()
    Dim controller As Site.AboutController
    Set controller = New Site.AboutController

    Assert.AreEqual Site.Versions.PlatformVersion, controller.About.platform
End Sub
