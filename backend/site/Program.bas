Attribute VB_Name = "Program"
Attribute VB_Description = "The site's entry point: what it is made of."
'@Folder("Site")
'@ModuleDescription("The site's entry point: what it is made of.")
Option Explicit

' The host runs this once, when it starts, and serves nothing if it fails.
Public Sub Run(ByVal builder As RDWeb.WebApplicationBuilder)
    ' A wrong setting stops the host here, before a visitor meets it. The options are made only to be checked, and dropped: each request is given its own.
    SiteOptions.Create builder.Configuration
    PublicDatabase.Check builder.Configuration

    AddServices builder.Services
End Sub

' Each service, and the class that provides it. A request that needs one is given its own: RDWeb calls the class's Create, with the services its parameters name.
' Each name is the class's default instance ('@PredeclaredId). RDWeb uses only its class.
Private Sub AddServices(ByVal services As RDWeb.ServiceCollection)
    services.AddScoped ISiteOptions, SiteOptions
    services.AddScoped IContentStore, ContentFolder
    services.AddScoped IPages, PublishedPages
    services.AddScoped IMessages, SqlMessages
    services.AddScoped ISwitches, SqlSwitches
    services.AddScoped IPublicDatabase, PublicDatabase
    services.AddScoped IDownloads, SqlDownloads
    services.AddScoped IPosts, SqlPosts
End Sub
