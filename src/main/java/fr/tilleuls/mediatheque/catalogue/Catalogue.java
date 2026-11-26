package fr.tilleuls.mediatheque.catalogue;

import fr.tilleuls.mediatheque.model.Document;

import java.text.Normalizer;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Optional;
import java.util.concurrent.locks.ReadWriteLock;
import java.util.concurrent.locks.ReentrantReadWriteLock;

/**
 * Le catalogue des documents de la médiathèque.
 */
public class Catalogue {

    private record Entree(Document document, String titreNormalise) {
    }

    private final List<Entree> entrees = new ArrayList<>();

    private final ReadWriteLock verrou = new ReentrantReadWriteLock();

    public void ajouter(Document document) {
        Entree entree = new Entree(document, sansAccents(document.titre()));
        verrou.writeLock().lock();
        try {
            entrees.add(entree);
        } finally {
            verrou.writeLock().unlock();
        }
    }

    public Optional<Document> parCode(String code) {
        verrou.readLock().lock();
        try {
            return entrees.stream()
                    .map(Entree::document)
                    .filter(document -> document.code().equals(code))
                    .findFirst();
        } finally {
            verrou.readLock().unlock();
        }
    }

    /**
     * Recherche par titre, sans tenir compte des majuscules ni des accents.
     *
     * @return au plus {@code maximum} documents, dans l'ordre du catalogue
     */
    public List<Document> rechercherParTitre(String texte, int maximum) {
        String recherche = sansAccents(texte);
        List<Document> resultats = new ArrayList<>();
        verrou.readLock().lock();
        try {
            for (Entree entree : entrees) {
                if (entree.titreNormalise().contains(recherche)) {
                    resultats.add(entree.document());
                    if (resultats.size() == maximum) {
                        break;
                    }
                }
            }
        } finally {
            verrou.readLock().unlock();
        }
        return resultats;
    }

    public int taille() {
        verrou.readLock().lock();
        try {
            return entrees.size();
        } finally {
            verrou.readLock().unlock();
        }
    }

    static String sansAccents(String texte) {
        return Normalizer.normalize(texte, Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "")
                .toLowerCase(Locale.ROOT);
    }
}
