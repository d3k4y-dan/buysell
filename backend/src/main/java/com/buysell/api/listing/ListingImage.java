package com.buysell.api.listing;

import jakarta.persistence.*;

@Entity
@Table(name = "listing_images")
public class ListingImage {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "listing_id")
    private Listing listing;
    private String fileName;

    protected ListingImage() {}

    ListingImage(Listing listing, String fileName) {
        this.listing = listing;
        this.fileName = fileName;
    }

    public Long getId() { return id; }
    public String getFileName() { return fileName; }
}
