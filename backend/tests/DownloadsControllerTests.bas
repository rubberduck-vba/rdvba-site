Attribute VB_Name = "DownloadsControllerTests"
'@Folder("SiteTests")
'@TestModule
Option Explicit

Private Const Address As String = "https://github.com/invented/tool/releases/download/v2/tool.zip"

' The switches of a site whose downloads are on, and the others off.
Private Function DownloadsOn() As FakeSwitches
    Set DownloadsOn = New FakeSwitches
    DownloadsOn.KeyOn = "downloads"
End Function

Private Function DownloadsWith(ByVal link As String) As FakeDownloads
    Set DownloadsWith = New FakeDownloads
    DownloadsWith.Link = link
    Set DownloadsWith.Given = New Collection
End Function

' The site's own service, over a database that can't be reached.
Private Function ControllerWithNoDatabase() As Site.DownloadsController
    Set ControllerWithNoDatabase = Site.DownloadsController.Create(Site.SqlDownloads.Create(New UnreachableDatabase), DownloadsOn)
End Function

'@TestMethod("Categories")
Public Sub Categories_GivesTheOnesOfItsService()
    Dim downloads As FakeDownloads
    Set downloads = DownloadsWith(Address)
    downloads.Given.Add New Site.DownloadCategoryResponse

    Dim answer As RDWeb.Result
    Set answer = Site.DownloadsController.Create(downloads, DownloadsOn).Categories

    Assert.AreEqual 200&, answer.StatusCode
    Assert.AreSame downloads.Given, answer.Body
End Sub

'@TestMethod("Categories")
Public Sub Categories_WithNothingPublished_IsAnEmptyList()
    Dim downloads As FakeDownloads
    Set downloads = DownloadsWith("")

    Dim answer As RDWeb.Result
    Set answer = Site.DownloadsController.Create(downloads, DownloadsOn).Categories

    Assert.AreEqual 200&, answer.StatusCode
    Assert.AreSame downloads.Given, answer.Body
End Sub

'@TestMethod("Categories")
Public Sub Categories_WhileTheSwitchIsOff_IsNotFound()
    Assert.AreEqual 404&, Site.DownloadsController.Create(DownloadsWith(Address), New FakeSwitches).Categories.StatusCode
End Sub

'@TestMethod("Categories")
Public Sub Categories_WhenTheDatabaseIsOutOfReach_IsItsError_AndNotAnEmptyList()
    Dim controller As Site.DownloadsController
    Set controller = ControllerWithNoDatabase

    ' Only an error that leaves the action reaches the handler. Under On Error Resume Next, Err would keep one that the action had swallowed.
    On Error GoTo Failed
    Dim answer As RDWeb.Result
    Set answer = controller.Categories
    Assert.Fail "the action answered, and raised no error"
    Exit Sub

Failed:
    Assert.AreEqual RDWeb.DataError.dataUnavailable, Err.Number
End Sub

'@TestMethod("Latest")
Public Sub Latest_OfAPublishedFile_RedirectsToItsAddress()
    Dim downloads As FakeDownloads
    Set downloads = DownloadsWith(Address)

    Dim answer As RDWeb.Result
    Set answer = Site.DownloadsController.Create(downloads, DownloadsOn).Latest("tool.zip")

    Assert.AreEqual 302&, answer.StatusCode
    Assert.AreEqual Address, answer.Location
    Assert.AreEqual "tool.zip", downloads.FileAsked
End Sub

'@TestMethod("Latest")
Public Sub Latest_OfAFileWithNothingPublished_IsNotFound()
    Assert.AreEqual 404&, Site.DownloadsController.Create(DownloadsWith(""), DownloadsOn).Latest("tool.zip").StatusCode
End Sub

'@TestMethod("Latest")
Public Sub Latest_WhileTheSwitchIsOff_IsNotFound()
    Assert.AreEqual 404&, Site.DownloadsController.Create(DownloadsWith(Address), New FakeSwitches).Latest("tool.zip").StatusCode
End Sub

'@TestMethod("Latest")
Public Sub Latest_WhenTheSwitchesAreOutOfReach_IsItsError_AndNotAMissingFile()
    Dim controller As Site.DownloadsController
    Set controller = Site.DownloadsController.Create(DownloadsWith(Address), Site.SqlSwitches.Create(New UnreachableDatabase))

    ' A switch that can't be read is not a switch that is off.
    On Error GoTo Failed
    Dim answer As RDWeb.Result
    Set answer = controller.Latest("tool.zip")
    Assert.Fail "the action answered, and raised no error"
    Exit Sub

Failed:
    Assert.AreEqual RDWeb.DataError.dataUnavailable, Err.Number
End Sub

'@TestMethod("Latest")
Public Sub Latest_WhenTheDatabaseIsOutOfReach_IsItsError_AndNotAMissingFile()
    Dim controller As Site.DownloadsController
    Set controller = ControllerWithNoDatabase

    ' Only an error that leaves the action reaches the handler. Under On Error Resume Next, Err would keep one that the action had swallowed.
    On Error GoTo Failed
    Dim answer As RDWeb.Result
    Set answer = controller.Latest("tool.zip")
    Assert.Fail "the action answered, and raised no error"
    Exit Sub

Failed:
    Assert.AreEqual RDWeb.DataError.dataUnavailable, Err.Number
End Sub
