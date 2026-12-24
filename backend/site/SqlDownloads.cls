VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "SqlDownloads"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The files the site offers, from the database."
'@Folder("Site.Services")
'@ModuleDescription("The files the site offers, from the database.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IDownloads

' The views of pub have no draft, and no category that has only drafts.
Private Const SqlPublished As String = _
    "SELECT c.key, c.title_en AS category_en, c.title_fr AS category_fr, " & _
    "c.description_en AS about_en, c.description_fr AS about_fr, " & _
    "d.title_en, d.title_fr, d.description_en, d.description_fr, " & _
    "d.version, d.released_on, d.url, d.file_name, d.size_bytes, d.sha256 " & _
    "FROM pub.download_category AS c JOIN pub.download AS d ON d.category_id = c.id " & _
    "ORDER BY c.position, c.id, d.position, d.released_on DESC NULLS LAST, d.id DESC"

Private Const SqlLink As String = _
    "SELECT url FROM pub.download WHERE file_name = @FileName " & _
    "ORDER BY released_on DESC NULLS LAST, id DESC LIMIT 1"

Private mPublic As IPublicDatabase

Public Function Create(ByVal database As IPublicDatabase) As IDownloads
    Dim made As SqlDownloads
    Set made = New SqlDownloads
    made.Inject database
    Set Create = made
End Function

Friend Sub Inject(ByVal database As IPublicDatabase)
    Set mPublic = database
End Sub

' One query, so the categories and their files are of the same moment. Its rows are in the order of the categories: a new key is a new category.
Private Function IDownloads_Published() As Collection
    Dim found As RDWeb.Rows
    Set found = mPublic.Database.Execute(SqlPublished)

    Dim categories As Collection
    Set categories = New Collection
    Dim category As DownloadCategoryResponse
    Dim key As String
    Dim i As Long
    For i = 1 To found.Count
        If found(i)("key") <> key Then
            key = found(i)("key")
            Set category = CategoryOf(found(i))
            categories.Add category
        End If
        category.downloadItems.Add ItemOf(found(i))
    Next
    Set IDownloads_Published = categories
End Function

Private Function IDownloads_LinkOf(ByVal fileName As String) As String
    Dim values As Object
    Set values = CreateObject("Scripting.Dictionary")
    values("FileName") = fileName

    Dim found As RDWeb.Rows
    Set found = mPublic.Database.Execute(SqlLink, values)
    If found.Count = 1 Then IDownloads_LinkOf = found(1)("url")
End Function

Private Function CategoryOf(ByVal row As RDWeb.Row) As DownloadCategoryResponse
    Dim made As DownloadCategoryResponse
    Set made = New DownloadCategoryResponse
    made.key = row("key")
    made.title = row("category_en")
    made.titleFR = row("category_fr")
    made.descriptionEN = row("about_en")
    made.descriptionFR = row("about_fr")
    Set made.downloadItems = New Collection
    Set CategoryOf = made
End Function

Private Function ItemOf(ByVal row As RDWeb.Row) As DownloadResponse
    Dim made As DownloadResponse
    Set made = New DownloadResponse
    made.title = row("title_en")
    made.titleFR = row("title_fr")
    made.descriptionEN = row("description_en")
    made.descriptionFR = row("description_fr")
    made.version = row("version")
    If Not IsNull(row("released_on")) Then made.avlbSinceDate = Dates.Utc(row("released_on"))
    made.downloadAssetExternalUrl = row("url")
    made.downloadFileName = row("file_name")
    made.size = row("size_bytes")
    made.sha256 = row("sha256")
    Set ItemOf = made
End Function
