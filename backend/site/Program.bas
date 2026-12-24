Attribute VB_Name = "Program"
Attribute VB_Description = "The site's entry point: what it is made of."
'@Folder("Site")
'@ModuleDescription("The site's entry point: what it is made of.")
Option Explicit

' The host runs this once, when it starts, and serves nothing if it fails.
Public Sub Run(ByVal builder As RDWeb.WebApplicationBuilder)
    ' Made only to be checked, and dropped: a wrong setting stops the host here, before a visitor meets it. Each request is given its own.
    SiteOptions.Create builder.Configuration

    AddServices builder.Services
End Sub

' Each service, and the class that provides it. A request that needs one is given its own: RDWeb calls the class's Create, with the services its parameters name.
Private Sub AddServices(ByVal services As RDWeb.ServiceCollection)
    services.AddScoped IClock, SystemClock
    services.AddScoped ISiteOptions, SiteOptions
    services.AddScoped IContentStore, ContentFolder
    services.AddScoped IPages, PublishedPages
    services.AddScoped IMessages, SiteMessages
    services.AddScoped ISwitches, DefaultSwitches
End Sub
