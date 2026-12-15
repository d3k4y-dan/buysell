package com.buysell.api.listing;

import jakarta.persistence.*;

@Entity
@Table(name = "categories")
public class Category {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Short id;
    private String name;

    public Short getId() { return id; }
    public String getName() { return name; }
}
