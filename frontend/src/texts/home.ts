import type { Text } from '../../pages.ts';

export const home = {
    title: { fr: 'RD-VBA : du VBA partout où .NET fonctionne', en: 'RD-VBA: VBA wherever .NET runs' },
    lead: {
        fr: 'RDCore lit, comprend et exécute le code VBA, VB6 et VBScript, hors de l\'éditeur Visual Basic. Son code source est ouvert, et il ne coûte rien.',
        en: 'RDCore reads, understands and runs VBA, VB6 and VBScript code, outside the Visual Basic Editor. It is open source, and it costs nothing.',
    },
    stone: { fr: 'VIVAT CUCUMIS, gravé dans la pierre', en: 'VIVAT CUCUMIS, carved in stone' },
    start: { fr: 'Commencer', en: 'Get started' },
    features: { fr: 'Aperçu des fonctionnalités', en: 'Features at a glance' },
    platform: {
        title: { fr: 'La plateforme RDCore', en: 'The RDCore platform' },
        editors: {
            fr: 'RDCore est un serveur de langage : c\'est de lui qu\'un éditeur tient les diagnostics, la complétion, la navigation et le renommage. HexIDE s\'y connecte par un complément, et Visual Studio Code par une extension.',
            en: 'RDCore is a language server: it gives an editor its diagnostics, completion, navigation and renaming. HexIDE connects to it with an add-in, and Visual Studio Code with an extension.',
        },
        prompt: {
            fr: 'C\'est aussi un moteur d\'exécution. Son invite de commandes exécute ce que vous tapez, comme les BASIC d\'autrefois. Donnez-lui un projet : elle l\'exécute, le débogue et en fait un programme.',
            en: 'It is also a runtime. Its command prompt runs what you type, like the BASICs of old. Give it a project, and it runs it, debugs it and makes a program of it.',
        },
        alpha: {
            fr: 'RDCore est en version alpha : il se télécharge et s\'essaie, et il change d\'une version à l\'autre.',
            en: 'RDCore is in alpha: you can download it and try it, and it changes from one version to the next.',
        },
        documentation: { fr: 'Documentation', en: 'Documentation' },
        source: { fr: 'RDCore sur GitHub', en: 'RDCore on GitHub' },
        sdk: { fr: 'Documentation du SDK (en anglais)', en: 'SDK documentation' },
    },
    rubberduck: {
        title: { fr: 'Rubberduck 2.x, le complément', en: 'Rubberduck 2.x, the add-in' },
        summary: {
            fr: 'Rubberduck ajoute à l\'éditeur Visual Basic d\'Office ce qui lui a toujours manqué : des tests unitaires, des inspections de code, des refactorisations et de quoi s\'y retrouver dans un grand projet. C\'est de lui que RDCore est né.',
            en: 'Rubberduck gives the Visual Basic Editor of Office what it always lacked: unit tests, code inspections, refactorings, and ways to find your way around a large project. RDCore grew out of it.',
        },
        logo: { fr: 'Ancien logo de Rubberduck', en: 'Rubberduck\'s former logo' },
        source: { fr: 'Rubberduck sur GitHub', en: 'Rubberduck on GitHub' },
        blog: { fr: 'Blogue (en anglais)', en: 'Blog' },
    },
} satisfies Record<string, Text | Record<string, Text>>;
