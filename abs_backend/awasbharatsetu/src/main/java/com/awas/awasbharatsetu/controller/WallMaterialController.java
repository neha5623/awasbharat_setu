package com.awas.awasbharatsetu.controller;
import com.awas.awasbharatsetu.model.WallMaterial;
import com.awas.awasbharatsetu.repositories.WallMaterialRepository;
import org.springframework.web.bind.annotation.*;
import org.springframework.beans.factory.annotation.Autowired;
import java.util.List;
import java.util.Optional;
// WallMaterial Controller
@RestController
@RequestMapping("/api/wallmaterials")
public class WallMaterialController {

    @Autowired
    private WallMaterialRepository repository;

    @GetMapping
    public List<WallMaterial> getAll() { return repository.findAll(); }

    @GetMapping("/{id}")
    public Optional<WallMaterial> getById(@PathVariable String id) { return repository.findById(id); }

    @PostMapping
    public WallMaterial create(@RequestBody WallMaterial wm) { return repository.save(wm); }

    @PutMapping("/{id}")
    public WallMaterial update(@PathVariable String id, @RequestBody WallMaterial wm) {
        wm.setId(id); return repository.save(wm);
    }

    @DeleteMapping("/{id}")
    public void delete(@PathVariable String id) { repository.deleteById(id); }
}