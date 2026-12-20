# ISTRUZIONI SEMPLICI — Come usare questo programma

Benvenuto! Questo piccolo programma serve a **creare il nuovo sito web
della pizzeria** a partire dalle pagine del vecchio sito.

Non serve essere un tecnico. Basta un computer con **Windows**.
Non serve installare niente.

---

## Da dove arriva questa cartella?

Se non hai ancora la cartella con i programmi, puoi scaricarla
da internet con un semplice link:

```
https://github.com/ssalone/mammamia/archive/refs/heads/main.zip
```

1. Apri il link: il browser scarica un file `main.zip`.
2. Clicca col tasto destro sul file e scegli **"Estrai tutto..."**.
3. Dentro trovi la cartella `mammamia-main`: questa e la
   "valigia" con tutti i programmi.

Il link scarica sempre la versione piu recente, aggiornata a
ogni modifica del programma.

---

## Che cosa c'è dentro questa cartella?

Pensa alla cartella come a una valigia. Dentro devono sempre stare
insieme, come i pezzi di una macchina, queste cose:

| Nome | Che cos'è |
|------|-----------|
| `aggiorna-sito.ps1`, `mostra-sito.ps1` e `make-shortcuts.ps1` | **I programmi che usi tu** (via le icone sul desktop) |
| `build-site.ps1` | Il motore: costruisce il nuovo sito (lo usano da soli, non lo toccare) |
| `site-template` (cartella) | Il "vestito" del nuovo sito: grafica e design |

Le pagine del vecchio sito possono stare **dove vuoi** sul tuo
computer (per esempio in una copia di sicurezza): al Passo 1 dici
al programma dove si trovano, e lui se lo ricorda da solo nel
file `aggiorna-sito.config.txt`. Se non dici niente, il programma
le cerca nella cartella `original-site` dentro la valigia.

Anche il **risultato** (il nuovo sito pronto da pubblicare) lo puoi
decidere tu al Passo 1: di solito e la cartella `new-site` dentro
la valigia, ma puoi anche scegliere un percorso qualsiasi sul tuo
computer, per esempio sul Desktop.

> **Importante:** i programmi e la cartella `site-template` devono
> restare sempre insieme nella stessa cartella. Se ne sposti uno
> da solo, il programma non funziona più. Le pagine del vecchio
> sito e la cartella del risultato puoi gestirle come vuoi.

> **Nota:** questa valigia **non contiene nessun dato della
> pizzeria**: niente menu, niente prezzi, niente foto, niente
> testi. A parte il nome "Mamma Mia" e il vestito (la grafica),
> dentro c'e solo la "macchina" che costruisce il nuovo sito a
> partire dalle pagine del vecchio. I contenuti veri arrivano
> sempre dalle pagine del vecchio sito sul tuo computer.

---

## Come si usa — passo per passo

### Passo 1 — La preparazione (solo la prima volta)

All'inizio serve una "finestrella nera", ma **una volta sola**:

1. Apri la cartella dove si trovano i programmi.
2. Clicca sulla barra degli indirizzi in alto, dove c'è scritto il
   nome della cartella.
3. Cancella tutto, scrivi `powershell` e premi **Invio**.
   Si apre una finestrella blu o nera: è il "telefono" con cui si
   parla al computer. Non aver paura, non rompe niente.
4. Copia e incolla questa riga e premi **Invio**:

```
powershell -NoProfile -ExecutionPolicy Bypass -File make-shortcuts.ps1
```

5. Il programma fa due domande:
   - **Dove si trovano le pagine del VECCHIO sito?**
     Premi **Invio** se sono già nella cartella `original-site`
     dentro la valigia. Se sono in un altro posto (per esempio in
     una copia di sicurezza), scrivi lì il percorso, per esempio
     `D:\backup\vecchio-sito`.
   - **Dove deve essere creato il NUOVO sito?**
     Premi **Invio**: va bene la cartella standard `new-site`.
6. Alla fine premi un tasto per chiudere la finestrella.

> Le risposte vengono salvate nel file `aggiorna-sito.config.txt`,
> che sta insieme ai programmi: da qui in poi non devi più
> rispondere a nessuna domanda.

> Se non hai nessuna copia del vecchio sito sul computer, chiedi
> una copia a chi ti ha preparato questo programma.

### Passo 2 — Costruire il nuovo sito (basta un doppio clic)

Sul desktop adesso c'è il collegamento **"Aggiorna sito Mamma Mia"**:

1. Fai **doppio clic** sull'icona.
2. Si apre una finestra e il programma lavora per pochi secondi.
3. Quando appare la scritta verde **FATTO!**, premi un tasto per
   chiudere la finestra.

Il nuovo sito e pronto nella cartella `new-site` (o in quella scelta
al Passo 1). Se qualcosa va storto appare **ERRORE** in rosso: i
dettagli vengono salvati nel file `aggiorna-sito-log.txt`, insieme
ai programmi, e si possono mostrare a chi ti aiuta.

### Passo 3 — Guardare il risultato

Sul desktop c'è anche il collegamento **"Mostra sito Mamma Mia"**:

1. Fai **doppio clic** sull'icona.
2. Il sito si apre nel browser, proprio come apparira su internet.
3. Quando hai finito di guardare, **chiudi la finestra del
   programma**: il sito di prova si spegne da solo.

Nella cartella del risultato trovi il nuovo sito:

```
new-site
  ├── index.html     (la pagina principale)
  ├── styles.css     (i colori e la grafica)
  ├── app.js         (il motore della pagina)
  ├── data.json      (il menu, gli orari, i contatti)
  └── images         (le foto)
```

### Passo 4 — Pubblicare il sito

La cartella `new-site` va caricata sullo spazio web della pizzeria
(presso il provider dove si paga il dominio, per esempio Strato,
IONOS, Host Europe…). Chi gestisce lo spazio web di solito aiuta
volentieri: basta dargli la cartella `new-site` e dirgli:
*"carica tutto questo"*.

Oppure si usa un programma gratuito come **FileZilla**:
si inseriscono i dati dello spazio web, si trascina la cartella
`new-site` nella finestra, e il gioco è fatto.

---

## Domande frequenti

**Il menu è cambiato. Che faccio?**
Niente panico: rimetti nel computer le pagine aggiornate del vecchio
sito (al posto di prima, dove le avevi messe al Passo 1) e poi fai
doppio clic su "Aggiorna sito Mamma Mia". Alla fine ricarichi
`new-site` su internet. Due minuti in tutto.

**Ho cancellato qualcosa per sbaglio.**
Scarica di nuovo il pacchetto completo con tutte le cartelle.

**Windows mi chiede "vuoi consentire a quest'app di apportare
modifiche?"**
È normale. Clicca **Sì**: è il programma che deve scrivere il nuovo
sito sul tuo disco.

**Non trovo le pagine del vecchio sito da nessuna parte.**
Controlla bene dove si trovano sul tuo computer (per esempio dentro
una copia di sicurezza). Il posto giusto e quello dove le mette
**web to date**, il programma con cui il sito viene curato. Se per
qualche incidente non c'e piu niente, nessun problema: apri il
progetto in web to date e fatti generare di nuovo le pagine sul tuo
computer. Se ancora non le trovi, chiedi una copia a chi cura il
sito con web to date (oppure una copia di sicurezza del progetto).

**La finestra dice "old site files not found" (ERRORE).**
Il programma non trova le pagine del vecchio sito nel posto che era
stato indicato al Passo 1. Guarda bene dove si trovano sul tuo
computer. Poi ripeti il Passo 1 (la preparazione) indicando il
percorso giusto, per esempio
`C:\Users\Maria\Desktop\vecchio-sito`.

**Il collegamento sul desktop non funziona piu.**
Forse la cartella dei programmi è stata spostata o rinominata.
Ripeti il Passo 1 (la preparazione): il collegamento viene creato
di nuovo con il percorso giusto.

**Devo installare Node, Python o altri programmi?**
No. Su Windows c'è già tutto quello che serve (si chiama PowerShell ed
è già dentro Windows).

**Posso spostare `new-site` dove voglio?**
Sì, una volta creato è una cartella normale: puoi copiarla su una chiavetta
USB, inviarla via email (compressa in ZIP) o caricarla sullo spazio web.

---

## Riassunto in una riga

> Prepari tutto una volta sola (Passo 1) → doppio clic su
> "Aggiorna" per costruire (Passo 2) → pubblichi `new-site`
> (Passo 4).

Buon lavoro — e buon appetito! 🍕
