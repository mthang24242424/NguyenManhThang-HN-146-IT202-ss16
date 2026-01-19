-- câu 1

create database if not exists quanlybanhang;
use quanlybanhang;

-- câu 2

create table customers (
    customer_id int auto_increment primary key,
    customer_name varchar(100) not null,
    phone varchar(20) not null unique,
    address varchar(255)
);

create table products (
    product_id int auto_increment primary key,
    product_name varchar(100) not null unique,
    price decimal(10,2) not null,
    quantity int not null check (quantity >= 0),
    category varchar(50) not null
);

create table employees (
    employee_id int auto_increment primary key,
    employee_name varchar(100) not null,
    birthday date,
    position varchar(50) not null,
    salary decimal(10,2) not null,
    revenue decimal(10,2) default 0
);

create table orders (
    order_id int auto_increment primary key,
    customer_id int,
    employee_id int,
    order_date datetime default current_timestamp,
    total_amount decimal(10,2) default 0,
    foreign key (customer_id) references customers(customer_id),
    foreign key (employee_id) references employees(employee_id)
);

create table orderdetails (
    order_detail_id int auto_increment primary key,
    order_id int,
    product_id int,
    quantity int not null check (quantity > 0),
    unit_price decimal(10,2) not null,
    foreign key (order_id) references orders(order_id),
    foreign key (product_id) references products(product_id)
);

-- câu 3

alter table customers
add email varchar(100) not null unique;

alter table employees
drop birthday;

-- câu 4

insert into customers (customer_name, phone, address, email) values
('a', '0901', 'hn', 'a@gmail.com'),
('b', '0902', 'hp', 'b@gmail.com'),
('c', '0903', 'dn', 'c@gmail.com'),
('d', '0904', 'hcm', 'd@gmail.com'),
('e', '0905', 'ct', 'e@gmail.com');

insert into products (product_name, price, quantity, category) values
('sp1', 10, 200, 'loai1'),
('sp2', 20, 150, 'loai1'),
('sp3', 30, 300, 'loai2'),
('sp4', 40, 80, 'loai2'),
('sp5', 50, 500, 'loai3');

insert into employees (employee_name, position, salary) values
('nv1', 'ql', 1000),
('nv2', 'nv', 800),
('nv3', 'nv', 850),
('nv4', 'nv', 900),
('nv5', 'nv', 950);

insert into orders (customer_id, employee_id, total_amount) values
(1, 1, 100),
(2, 2, 200),
(3, 3, 300),
(1, 2, 400),
(4, 1, 500);

insert into orderdetails (order_id, product_id, quantity, unit_price) values
(1, 1, 10, 10),
(1, 2, 5, 20),
(2, 3, 20, 30),
(3, 1, 50, 10),
(4, 5, 100, 50);

-- câu 5

select customer_id, customer_name, email, phone, address
from customers;

update products
set product_name = 'laptop dell xps', price = 99.99
where product_id = 1;

select o.order_id, c.customer_name, e.employee_name, o.total_amount, o.order_date
from orders o
join customers c on o.customer_id = c.customer_id
join employees e on o.employee_id = e.employee_id;

-- câu 6

select c.customer_id, c.customer_name, count(o.order_id) as total_orders
from customers c
left join orders o on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name;

select e.employee_id, e.employee_name, sum(o.total_amount) as revenue
from employees e
join orders o on e.employee_id = o.employee_id
where year(o.order_date) = year(curdate())
group by e.employee_id, e.employee_name;

select p.product_id, p.product_name, sum(od.quantity) as total_quantity
from products p
join orderdetails od on p.product_id = od.product_id
join orders o on od.order_id = o.order_id
where month(o.order_date) = month(curdate())
and year(o.order_date) = year(curdate())
group by p.product_id, p.product_name
having sum(od.quantity) > 100
order by total_quantity desc;

-- câu 7

select c.customer_id, c.customer_name
from customers c
left join orders o on c.customer_id = o.customer_id
where o.order_id is null;

select *
from products
where price > (select avg(price) from products);

select c.customer_id, c.customer_name, sum(o.total_amount) as total_spent
from customers c
join orders o on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name
having sum(o.total_amount) = (
    select max(total)
    from (
        select sum(total_amount) as total
        from orders
        group by customer_id
    ) t
);

-- câu 8

create view view_order_list as
select o.order_id, c.customer_name, e.employee_name, o.total_amount, o.order_date
from orders o
join customers c on o.customer_id = c.customer_id
join employees e on o.employee_id = e.employee_id
order by o.order_date desc;

create view view_order_detail_product as
select od.order_detail_id, p.product_name, od.quantity, od.unit_price
from orderdetails od
join products p on od.product_id = p.product_id
order by od.quantity desc;

-- câu 9

delimiter $$

create procedure proc_insert_employee (
    in p_name varchar(100),
    in p_position varchar(50),
    in p_salary decimal(10,2),
    out p_employee_id int
)
begin
    insert into employees (employee_name, position, salary)
    values (p_name, p_position, p_salary);

    set p_employee_id = last_insert_id();
end$$

create procedure proc_get_orderdetails (
    in p_order_id int
)
begin
    select *
    from orderdetails
    where order_id = p_order_id;
end$$

create procedure proc_cal_total_amount_by_order (
    in p_order_id int,
    out p_total int
)
begin
    select count(distinct product_id)
    into p_total
    from orderdetails
    where order_id = p_order_id;
end$$

delimiter ;

-- câu 10

delimiter $$

create trigger trigger_after_insert_order_details
before insert on orderdetails
for each row
begin
    if (select quantity from products where product_id = new.product_id) < new.quantity then
        signal sqlstate '45000'
        set message_text = 'so luong san pham trong kho khong du';
    else
        update products
        set quantity = quantity - new.quantity
        where product_id = new.product_id;
    end if;
end$$

delimiter ;

-- câu 11

delimiter $$

create procedure proc_insert_order_details (
    in p_order_id int,
    in p_product_id int,
    in p_quantity int,
    in p_unit_price decimal(10,2)
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    insert into orderdetails (order_id, product_id, quantity, unit_price)
    values (p_order_id, p_product_id, p_quantity, p_unit_price);

    update orders
    set total_amount = total_amount + (p_quantity * p_unit_price)
    where order_id = p_order_id;

    commit;
end$$

delimiter ;
