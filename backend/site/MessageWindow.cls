VERSION 1.0 CLASS
BEGIN
  MultiUse = -1  'True
END
Attribute VB_Name = "MessageWindow"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = False
Attribute VB_Exposed = False
Attribute VB_Description = "When the site's message starts and stops showing, in UTC."
'@Folder("Site")
'@ModuleDescription("When the site's message starts and stops showing, in UTC.")
Option Explicit

' the members of content/message.json that are dates: JSON gives a member declared As Date its date.
Public activation As Date
Public expiration As Date
