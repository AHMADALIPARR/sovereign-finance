// Hermetic Crystallization — Hermetic Array.
// APL-derived array algebra over exact int64 values. Rank, shape, strides
// are explicit; every access is bounds-checked; arithmetic overflow fails
// closed instead of wrapping silently. This is the canonical classical
// array semantics. It is NOT APL: no APL interpreter is claimed.
#pragma once

#include <cstddef>
#include <string>
#include <vector>

#include "common.hpp"

namespace hermetic {

class Array {
 public:
  Array() = default;
  Array(std::vector<std::int64_t> data, std::vector<std::size_t> shape)
      : data_(std::move(data)), shape_(std::move(shape)) {
    std::size_t want = 1;
    for (std::size_t d : shape_) want = want * d;  // shape sizes are small by construction
    if (want != data_.size())
      throw Error("array data length does not match shape");
    compute_strides();
  }

  static Array scalar(std::int64_t v) { return Array({v}, {}); }
  static Array vector(std::vector<std::int64_t> v) {
    return Array(std::move(v), {v.size()});
  }
  static Array zeros(std::vector<std::size_t> shape) {
    std::size_t n = 1;
    for (std::size_t d : shape) n *= d;
    return Array(std::vector<std::int64_t>(n, 0), std::move(shape));
  }
  static Array iota(std::size_t n) {
    std::vector<std::int64_t> d(n);
    for (std::size_t i = 0; i < n; ++i) d[i] = static_cast<std::int64_t>(i);
    return Array(std::move(d), {n});
  }

  std::size_t rank() const { return shape_.size(); }
  const std::vector<std::size_t>& shape() const { return shape_; }
  std::size_t size() const { return data_.size(); }
  const std::vector<std::int64_t>& data() const { return data_; }

  // Flat access, bounds-checked.
  std::int64_t at_flat(std::size_t i) const {
    if (i >= data_.size()) throw Error("array flat index out of bounds");
    return data_[i];
  }
  // Multi-index access, bounds-checked per axis.
  std::int64_t at(const std::vector<std::size_t>& idx) const {
    return data_[flat_index(idx)];
  }
  void set(const std::vector<std::size_t>& idx, std::int64_t v) {
    data_[flat_index(idx)] = v;
  }

  std::size_t flat_index(const std::vector<std::size_t>& idx) const {
    if (idx.size() != shape_.size()) throw Error("array index rank mismatch");
    std::size_t flat = 0;
    for (std::size_t a = 0; a < shape_.size(); ++a) {
      if (idx[a] >= shape_[a]) throw Error("array index out of bounds");
      flat += idx[a] * strides_[a];
    }
    return flat;
  }

  Array reshape(std::vector<std::size_t> new_shape) const {
    std::size_t want = 1;
    for (std::size_t d : new_shape) want *= d;
    if (want != data_.size()) throw Error("reshape size mismatch");
    return Array(data_, std::move(new_shape));
  }

  // Transpose by axis permutation (default: reverse axes).
  Array transpose(std::vector<std::size_t> perm) const {
    if (perm.size() != shape_.size()) throw Error("transpose permutation rank mismatch");
    std::vector<bool> seen(shape_.size(), false);
    for (std::size_t p : perm) {
      if (p >= shape_.size() || seen[p]) throw Error("transpose permutation invalid");
      seen[p] = true;
    }
    std::vector<std::size_t> new_shape(shape_.size());
    for (std::size_t i = 0; i < perm.size(); ++i) new_shape[i] = shape_[perm[i]];
    Array out = zeros(new_shape);
    std::vector<std::size_t> idx(shape_.size(), 0);
    for (std::size_t flat = 0; flat < data_.size(); ++flat) {
      std::size_t rem = flat;
      for (std::size_t a = shape_.size(); a-- > 0;) {
        idx[a] = rem % shape_[a];
        rem /= shape_[a];
      }
      std::vector<std::size_t> nidx(perm.size());
      for (std::size_t i = 0; i < perm.size(); ++i) nidx[i] = idx[perm[i]];
      out.set(nidx, data_[flat]);
    }
    return out;
  }

  // Reductions over all elements (exact, overflow-checked).
  std::int64_t reduce_sum() const {
    std::int64_t acc = 0;
    for (std::int64_t v : data_) acc = checked_add(acc, v);
    return acc;
  }
  std::int64_t reduce_prod() const {
    std::int64_t acc = 1;
    for (std::int64_t v : data_) acc = checked_mul(acc, v);
    return acc;
  }
  std::int64_t reduce_min() const {
    if (data_.empty()) throw Error("reduce_min of empty array");
    std::int64_t m = data_[0];
    for (std::int64_t v : data_) m = v < m ? v : m;
    return m;
  }
  std::int64_t reduce_max() const {
    if (data_.empty()) throw Error("reduce_max of empty array");
    std::int64_t m = data_[0];
    for (std::int64_t v : data_) m = v > m ? v : m;
    return m;
  }

  // Prefix scan (inclusive) along the flat order.
  Array scan_sum() const {
    std::vector<std::int64_t> out;
    out.reserve(data_.size());
    std::int64_t acc = 0;
    for (std::int64_t v : data_) {
      acc = checked_add(acc, v);
      out.push_back(acc);
    }
    return Array(std::move(out), shape_);
  }

  // Elementwise binary op with right-aligned broadcasting (rank-0..N).
  static Array broadcast_add(const Array& a, const Array& b) {
    return broadcast_op(a, b, [](std::int64_t x, std::int64_t y) { return checked_add(x, y); });
  }
  static Array broadcast_mul(const Array& a, const Array& b) {
    return broadcast_op(a, b, [](std::int64_t x, std::int64_t y) { return checked_mul(x, y); });
  }

  // Outer product (rank a+b).
  static Array outer(const Array& a, const Array& b) {
    std::vector<std::size_t> shape = a.shape_;
    shape.insert(shape.end(), b.shape_.begin(), b.shape_.end());
    std::vector<std::int64_t> out;
    out.reserve(a.size() * b.size());
    for (std::int64_t x : a.data_)
      for (std::int64_t y : b.data_) out.push_back(checked_mul(x, y));
    return Array(std::move(out), std::move(shape));
  }

  // Inner product: dot over the last axis of a and first axis of b (vectors: plain dot).
  static std::int64_t inner(const Array& a, const Array& b) {
    if (a.size() != b.size()) throw Error("inner product size mismatch");
    std::int64_t acc = 0;
    for (std::size_t i = 0; i < a.size(); ++i)
      acc = checked_add(acc, checked_mul(a.data_[i], b.data_[i]));
    return acc;
  }

  // 2D matrix multiplication, exact and overflow-checked.
  static Array matmul(const Array& a, const Array& b) {
    if (a.rank() != 2 || b.rank() != 2) throw Error("matmul requires rank 2");
    if (a.shape()[1] != b.shape()[0]) throw Error("matmul inner dimension mismatch");
    std::size_t m = a.shape()[0], k = a.shape()[1], n = b.shape()[1];
    Array out = zeros({m, n});
    for (std::size_t i = 0; i < m; ++i)
      for (std::size_t j = 0; j < n; ++j) {
        std::int64_t acc = 0;
        for (std::size_t t = 0; t < k; ++t)
          acc = checked_add(acc, checked_mul(a.at({i, t}), b.at({t, j})));
        out.set({i, j}, acc);
      }
    return out;
  }

  std::string to_string() const {
    std::string s = "[";
    for (std::size_t i = 0; i < data_.size(); ++i) {
      if (i) s += " ";
      s += std::to_string(data_[i]);
    }
    s += "]";
    return s;
  }

 private:
  template <typename F>
  static Array broadcast_op(const Array& a, const Array& b, F f) {
    std::size_t r = a.rank() > b.rank() ? a.rank() : b.rank();
    std::vector<std::size_t> shape(r, 1);
    for (std::size_t i = 0; i < r; ++i) {
      std::size_t da = i < r - a.rank() ? 1 : a.shape()[i - (r - a.rank())];
      std::size_t db = i < r - b.rank() ? 1 : b.shape()[i - (r - b.rank())];
      if (da != db && da != 1 && db != 1) throw Error("broadcast shape mismatch");
      shape[i] = da > db ? da : db;
    }
    std::size_t n = 1;
    for (std::size_t d : shape) n *= d;
    std::vector<std::int64_t> out(n);
    for (std::size_t flat = 0; flat < n; ++flat) {
      std::vector<std::size_t> idx(r);
      std::size_t rem = flat;
      for (std::size_t i = r; i-- > 0;) {
        idx[i] = rem % shape[i];
        rem /= shape[i];
      }
      out[flat] = f(a.at_broadcast(idx, r), b.at_broadcast(idx, r));
    }
    return Array(std::move(out), std::move(shape));
  }
  std::int64_t at_broadcast(const std::vector<std::size_t>& idx, std::size_t r) const {
    std::size_t off = r - rank();
    std::vector<std::size_t> sub(rank());
    for (std::size_t i = 0; i < rank(); ++i) {
      std::size_t want = idx[off + i];
      sub[i] = shape_[i] == 1 ? 0 : want;
    }
    return at(sub);
  }
  void compute_strides() {
    strides_.assign(shape_.size(), 1);
    for (std::size_t i = shape_.size(); i-- > 0;) {
      if (i + 1 < shape_.size()) strides_[i] = strides_[i + 1] * shape_[i + 1];
    }
  }

  std::vector<std::int64_t> data_;
  std::vector<std::size_t> shape_;
  std::vector<std::size_t> strides_;
};

inline void selftest_array(T& t) {
  Array v = Array::vector({1, 2, 3, 4});
  t.check(v.rank() == 1 && v.size() == 4, "vector rank/size");
  t.check(v.reduce_sum() == 10, "reduce sum 1+2+3+4=10");
  t.check(v.reduce_prod() == 24, "reduce prod=24");
  t.check(v.reduce_min() == 1 && v.reduce_max() == 4, "reduce min/max");
  t.check(v.scan_sum().data() == std::vector<std::int64_t>({1, 3, 6, 10}), "scan sum");
  t.check(v.at({2}) == 3, "indexing");
  t.expect_error("index out of bounds fails closed", [&] { (void)v.at({4}); });
  t.expect_error("rank mismatch fails closed", [&] { (void)v.at({0, 0}); });
  Array m = Array::vector({1, 2, 3, 4}).reshape({2, 2});
  t.check(m.at({1, 0}) == 3, "reshape row-major");
  t.check(m.transpose({1, 0}).at({0, 1}) == 3, "transpose");
  t.expect_error("reshape size mismatch fails closed",
                 [&] { (void)v.reshape({3, 3}); });
  Array a = Array::vector({1, 2, 3});
  Array b = Array::vector({4, 5, 6});
  t.check(Array::inner(a, b) == 32, "inner product 1*4+2*5+3*6=32");
  t.check(Array::outer(a, b).shape() == std::vector<std::size_t>({3, 3}), "outer shape");
  t.check(Array::outer(a, b).at({1, 2}) == 12, "outer value");
  Array m1 = Array::vector({1, 2, 3, 4}).reshape({2, 2});
  Array m2 = Array::vector({5, 6, 7, 8}).reshape({2, 2});
  Array mm = Array::matmul(m1, m2);
  t.check(mm.at({0, 0}) == 19 && mm.at({0, 1}) == 22 && mm.at({1, 0}) == 43 &&
              mm.at({1, 1}) == 50,
          "matmul [[1,2],[3,4]] x [[5,6],[7,8]]");
  Array s = Array::broadcast_add(Array::vector({1, 2, 3}), Array::scalar(10));
  t.check(s.data() == std::vector<std::int64_t>({11, 12, 13}), "broadcast scalar add");
  Array bm = Array::broadcast_mul(Array::vector({1, 2, 3}).reshape({3, 1}),
                                  Array::vector({10, 20}).reshape({1, 2}));
  t.check(bm.shape() == std::vector<std::size_t>({3, 2}) && bm.at({2, 1}) == 60,
          "broadcast 3x1 * 1x2");
  t.expect_error("broadcast mismatch fails closed",
                 [&] { (void)Array::broadcast_add(Array::vector({1, 2}), Array::vector({1, 2, 3})); });
  t.expect_error("overflow fails closed, never wraps",
                 [&] { (void)Array::vector({INT64_MAX, 1}).reduce_sum(); });
  t.check(Array::iota(4).data() == std::vector<std::int64_t>({0, 1, 2, 3}), "iota");
}

}  // namespace hermetic
