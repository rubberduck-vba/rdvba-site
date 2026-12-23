Attribute VB_Name = "Switches"
Attribute VB_Description = "The site's switches: the key, the texts and the default of each."
'@Folder("Site")
'@ModuleDescription("The site's switches: the key, the texts and the default of each.")
Option Explicit

' A default is the safe one: what the site does when nothing else says whether the switch is on.
Public Function All() As Collection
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

    Set All = declared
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
