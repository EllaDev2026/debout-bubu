// Un clic sur l'icône ouvre l'app dans une petite fenêtre, au format d'un téléphone.
chrome.action.onClicked.addListener(() => chrome.windows.create({ url: 'telephone.html', type: 'popup', width: 470, height: 960 }));
