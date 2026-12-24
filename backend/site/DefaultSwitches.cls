VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "DefaultSwitches"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = True
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = True
Attribute VB_Description = "The site's switches, each at its default: the key, the texts and the value."
'@Folder("Site.Services")
'@ModuleDescription("The site's switches, each at its default: the key, the texts and the value.")
'@PredeclaredId
'@Exposed
Option Explicit

Implements ISwitches

Public Function Create() As ISwitches
    Set Create = New DefaultSwitches
End Function

' A default is the safe one: what the site does when nothing else says whether the switch is on.
Private Function ISwitches_All() As Collection
    Dim declared As Collection
    Set declared = New Collection

    declared.Add SwitchOf("downloads", True, "Downloads", "Téléchargements", _
        "Site downloads are currently not available.", "Les téléchargements ne sont présentement pas disponibles sur le site.", _
        "Download links are enabled.", "Les liens de téléchargement sont disponibles.")
    declared.Add SwitchOf("signups", False, "Sign-ups", "Inscriptions", _
        "New accounts cannot currently be created.", "Il n'est présentement pas possible de créer un compte.", _
        "New accounts can be created.", "Il est possible de créer un compte.")
    declared.Add SwitchOf("github", False, "GitHub accounts", "Comptes GitHub", _
        "GitHub accounts cannot currently be linked.", "Il n'est présentement pas possible de lier un compte GitHub.", _
        "GitHub accounts can be linked.", "Il est possible de lier un compte GitHub.")

    Set ISwitches_All = declared
End Function

Private Function ISwitches_IsOn(ByVal key As String) As Boolean
    Dim found As Variant
    For Each found In ISwitches_All
        If found.key = key Then ISwitches_IsOn = found.value
    Next
End Function

Private Function SwitchOf(ByVal key As String, ByVal value As Boolean, ByVal titleEN As String, ByVal titleFR As String, _
    ByVal offEN As String, ByVal offFR As String, ByVal onEN As String, ByVal onFR As String) As SwitchResponse
    Dim made As SwitchResponse
    Set made = New SwitchResponse
    made.key = key
    made.value = value
    made.titleEN = titleEN
    made.titleFR = titleFR
    made.userDescriptionEN = offEN
    made.userDescriptionFR = offFR
    made.userDescriptionEnabledEN = onEN
    made.userDescriptionEnabledFR = onFR
    Set SwitchOf = made
End Function
