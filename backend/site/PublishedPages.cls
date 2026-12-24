VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "PublishedPages"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The texts of the site's pages, from its published content."
'@Folder("Site.Services")
'@ModuleDescription("The texts of the site's pages, from its published content.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements IPages

Private mStore As IContentStore

Public Function Create(ByVal store As IContentStore) As IPages
    Dim made As PublishedPages
    Set made = New PublishedPages
    made.Inject store
    Set Create = made
End Function

Friend Sub Inject(ByVal store As IContentStore)
    Set mStore = store
End Sub

Private Function IPages_Find(ByVal page As String, ByVal lang As String) As ContentResponse
    Dim path As String
    path = Pages.PathOf(page, lang)
    If Len(path) = 0 Then Exit Function

    ' The file has the page's version too, which the answer leaves out.
    Dim published As Object
    Set published = JsonValue.Deserialize(mStore.TextOf(path))

    Dim found As ContentResponse
    Set found = New ContentResponse
    found.content = published.Item("content")
    Set IPages_Find = found
End Function
