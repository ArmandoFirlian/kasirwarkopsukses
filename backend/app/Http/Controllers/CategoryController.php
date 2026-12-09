<?php

namespace App\Http\Controllers;

use App\Exceptions\ApiException;
use App\Http\Requests\StoreCategoryRequest;
use App\Http\Requests\UpdateCategoryRequest;
use App\Http\Resources\CategoryResource;
use App\Models\Category;
use App\Support\ApiResponse;

class CategoryController extends Controller
{
    public function index()
    {
        $categories = Category::query()->orderBy('name')->get();

        return ApiResponse::success(CategoryResource::collection($categories));
    }

    public function show(int $id)
    {
        $category = Category::findOrFail($id);

        return ApiResponse::success(new CategoryResource($category));
    }

    public function store(StoreCategoryRequest $request)
    {
        $category = Category::create($request->validated());

        return ApiResponse::success(
            new CategoryResource($category->fresh()),
            'Kategori berhasil ditambahkan',
            201
        );
    }

    public function update(UpdateCategoryRequest $request, int $id)
    {
        $category = Category::findOrFail($id);
        $category->update($request->validated());

        return ApiResponse::success(
            new CategoryResource($category->fresh()),
            'Kategori berhasil diperbarui'
        );
    }

    public function destroy(int $id)
    {
        $category = Category::findOrFail($id);

        if ($category->products()->exists()) {
            throw ApiException::conflict('Kategori masih digunakan oleh produk.');
        }

        $category->delete();

        return ApiResponse::success(null, 'Kategori berhasil dihapus');
    }
}
